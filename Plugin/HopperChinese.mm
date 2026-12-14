// HopperChinese.mm — Simplified Chinese localization plugin for Hopper Disassembler
// Implements the official HopperTool plugin protocol.
// Does not link AppKit; all UI classes are accessed at runtime via objc_getClass + objc_msgSend.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include "HopperPlugin.h"
#include "HopperTool.h"

#import <AppKit/AppKit.h>

// NSApp is an AppKit global symbol; use runtime sharedApplication to avoid linking AppKit.
static NSApplication *i18nApp(void) {
    return ((NSApplication *(*)(id, SEL))objc_msgSend)(
        objc_getClass("NSApplication"), @selector(sharedApplication));
}
#define NSApp i18nApp()

// Forward declarations
static void installLocalizationHooks(void);
static void localizeExistingUI(void);
static void localizeViewTree(NSView *view);

// ---- Hopper plugin protocol implementation --------------------------------
@interface HopperChinese : NSObject <HopperTool>
@end

@implementation HopperChinese

+ (int)sdkVersion { return 6; }
- (int)sdkVersion { return 6; }

+ (HopperPluginType)pluginType { return (HopperPluginType)1; }  // Plugin_Tool
- (HopperPluginType)pluginType { return (HopperPluginType)1; }

+ (NSString *)pluginUUID { return @"A1B2C3D4-5678-4ABC-9DEF-HOPPERCHINESE"; }
- (NSString *)pluginUUID { return [HopperChinese pluginUUID]; }

+ (NSString *)pluginName { return @"Hopper Chinese"; }
- (NSString *)pluginName { return [HopperChinese pluginName]; }

+ (NSString *)pluginDescription { return @"Simplified Chinese localization layer"; }
- (NSString *)pluginDescription { return [HopperChinese pluginDescription]; }

+ (NSString *)pluginAuthor { return @"OopsUnix"; }
- (NSString *)pluginAuthor { return [HopperChinese pluginAuthor]; }

+ (NSString *)pluginCopyright { return @"local use only"; }
- (NSString *)pluginCopyright { return [HopperChinese pluginCopyright]; }

+ (NSString *)pluginVersion { return @"1.0.0"; }
- (NSString *)pluginVersion { return [HopperChinese pluginVersion]; }

+ (NSString *)commandLineIdentifiers { return @""; }
- (NSString *)commandLineIdentifiers { return [HopperChinese commandLineIdentifiers]; }

+ (NSArray *)toolMenuDescription { return @[]; }
- (NSArray *)toolMenuDescription { return [HopperChinese toolMenuDescription]; }

+ (instancetype)initWithHopperServices:(id)services { return [self new]; }
- (instancetype)initWithHopperServices:(id)services {
    self = [super init];
    if (self) {
        // Initialize on the main thread: install localization hooks and walk existing UI.
        installLocalizationHooks();
        localizeExistingUI();
        // Periodic walk: cover late-created panels, sheets, and NIB-bound static text.
        [NSTimer scheduledTimerWithTimeInterval:2.0 repeats:YES block:^(NSTimer *t) {
            localizeExistingUI();
        }];
        // Localize immediately when a window becomes key.
        [[NSNotificationCenter defaultCenter] addObserverForName:@"NSWindowDidBecomeKeyNotification"
            object:nil queue:[NSOperationQueue mainQueue]
            usingBlock:^(NSNotification *n) {
                NSWindow *w = n.object;
                if ([w isKindOfClass:objc_getClass("NSWindow")]) localizeViewTree(w.contentView);
            }];
        NSLog(@"[HopperChinese] timers and observers installed");
    }
    return self;
}
@end

// Minimal method swizzle (replace instance method implementation, keep original IMP).
static BOOL hookInstance(Class cls, SEL sel, IMP newImp, const char *name, IMP *outOrig) {
    if (!cls || !sel || !newImp) return NO;
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) { NSLog(@"[HopperChinese] missing %s", name); return NO; }
    IMP orig = method_getImplementation(m);
    if (outOrig) *outOrig = orig;
    method_setImplementation(m, newImp);
    return YES;
}

// ---- Localization hooks ---------------------------------------------------

// Translation loading and UI hooks
// ---------------------------------------------------------------------------
static NSDictionary<NSString *, NSString *> *gZhDict = nil;
static NSMutableSet<NSString *> *gI18nSeen = nil;
static FILE *g_i18nLog = NULL;

static IMP s_origMenuItemSetTitle = NULL;
static IMP s_origMenuItemSetTitleWithMnemonic = NULL;
static IMP s_origWindowSetTitle = NULL;
static IMP s_origToolbarSetLabel = NULL;
static IMP s_origTextFieldSetString = NULL;
static IMP s_origTextViewSetString = NULL;
static IMP s_origTextStorageSetAttributed = NULL;
static IMP s_origTextFieldSetAttributed = NULL;
static IMP s_origTextFieldSetPlaceholder = NULL;
static IMP s_origAlertSetMessage = NULL;
static IMP s_origAlertSetInformative = NULL;
static IMP s_origBundleLocalized = NULL;

static void openI18nLog(void) { /* no-op in plugin */ }

static BOOL containsCJK(NSString *s) {
    if (!s) return NO;
    for (NSUInteger i = 0; i < s.length; i++) {
        unichar ch = [s characterAtIndex:i];
        if ((ch >= 0x3400 && ch <= 0x9FFF) || (ch >= 0xF900 && ch <= 0xFAFF) ||
            (ch >= 0xFF00 && ch <= 0xFFEF)) return YES;
    }
    return NO;
}

static void logUntranslated(NSString *s) { (void)s; /* no-op */ }

static BOOL isAppNameText(NSString *s) {
    if (!s) return NO;
    // Keep the application name in English (Dock, main menu, About panel).
    return [s isEqualToString:@"Hopper Disassembler"] ||
           [s isEqualToString:@"Hopper"] ||
           [s hasPrefix:@"Hopper Disassembler"] && s.length <= 30;
}

static NSString *translateText(NSString *s) {
    if (!s || !s.length || containsCJK(s)) return s;
    if (isAppNameText(s)) return s;   // never translate the app name
    NSString *t = gZhDict[s];
    if (t.length) return t;
    // number + unit strings (e.g. "120463 labels")
    static NSString *unitSuffixes[] = {@" labels", @" procedures", @" segments", @" strings"};
    static NSString *unitZh[] = {@" 个标签", @" 个过程", @" 个段", @" 个字符串"};
    for (NSUInteger i = 0; i < 4; i++) {
        if ([s hasSuffix:unitSuffixes[i]]) {
            NSString *prefix = [s substringToIndex:s.length - unitSuffixes[i].length];
            return [prefix stringByAppendingString:unitZh[i]];
        }
    }
    logUntranslated(s);
    return s;
}

static void loadTranslations(void) {
    // Load translations from the plugin bundle (Contents/Resources/HopperZhHans.json).
    NSBundle *pluginBundle = [NSBundle bundleForClass:[HopperChinese class]];
    NSString *path = [pluginBundle pathForResource:@"HopperZhHans" ofType:@"json"];
    if (!path) { NSLog(@"[HopperChinese] translation json missing in plugin bundle"); return; }
    NSData *data = [NSData dataWithContentsOfFile:path];
    NSError *error = nil;
    id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
    if (![obj isKindOfClass:objc_getClass("NSDictionary")] || error) {
        NSLog(@"[HopperChinese] json invalid: %@", error.localizedDescription);
        return;
    }
    gZhDict = [(NSDictionary *)obj copy];
    NSLog(@"[HopperChinese] loaded %lu translations", (unsigned long)gZhDict.count);
}

static void myMenuItemSetTitle(id self, SEL cmd, NSString *title) {
    if (!s_origMenuItemSetTitle) return;
    ((void (*)(id, SEL, NSString *))s_origMenuItemSetTitle)(self, cmd, translateText(title));
}
static void myMenuItemSetTitleWithMnemonic(id self, SEL cmd, NSString *title) {
    if (!s_origMenuItemSetTitleWithMnemonic) return;
    ((void (*)(id, SEL, NSString *))s_origMenuItemSetTitleWithMnemonic)(self, cmd, translateText(title));
}
static void myWindowSetTitle(id self, SEL cmd, NSString *title) {
    if (!s_origWindowSetTitle) return;
    ((void (*)(id, SEL, NSString *))s_origWindowSetTitle)(self, cmd, translateText(title));
}
static void myToolbarSetLabel(id self, SEL cmd, NSString *label) {
    if (!s_origToolbarSetLabel) return;
    ((void (*)(id, SEL, NSString *))s_origToolbarSetLabel)(self, cmd, translateText(label));
}
static void myTextFieldSetString(id self, SEL cmd, NSString *text) {
    if (!s_origTextFieldSetString) return;
    ((void (*)(id, SEL, NSString *))s_origTextFieldSetString)(self, cmd, translateText(text));
}
static void myTextViewSetString(id self, SEL cmd, NSString *text) {
    if (!s_origTextViewSetString) return;
    ((void (*)(id, SEL, NSString *))s_origTextViewSetString)(self, cmd, translateText(text));
}
static void myTextStorageSetAttributed(id self, SEL cmd, NSAttributedString *attr) {
    if (!s_origTextStorageSetAttributed || !attr) return;
    NSString *s = translateText(attr.string);
    if ([s isEqualToString:attr.string]) {
        ((void (*)(id, SEL, NSAttributedString *))s_origTextStorageSetAttributed)(self, cmd, attr);
        return;
    }
    NSDictionary *attrs = attr.length ? [attr attributesAtIndex:0 effectiveRange:NULL] : @{};
    NSAttributedString *replaced = [[NSAttributedString alloc] initWithString:s attributes:attrs];
    ((void (*)(id, SEL, NSAttributedString *))s_origTextStorageSetAttributed)(self, cmd, replaced);
}
static void myTextFieldSetAttributed(id self, SEL cmd, NSAttributedString *attr) {
    if (!s_origTextFieldSetAttributed || !attr) return;
    NSString *s = translateText(attr.string);
    if ([s isEqualToString:attr.string]) {
        ((void (*)(id, SEL, NSAttributedString *))s_origTextFieldSetAttributed)(self, cmd, attr);
        return;
    }
    NSDictionary *attrs = attr.length ? [attr attributesAtIndex:0 effectiveRange:NULL] : @{};
    NSAttributedString *replaced = [[NSAttributedString alloc] initWithString:s attributes:attrs];
    ((void (*)(id, SEL, NSAttributedString *))s_origTextFieldSetAttributed)(self, cmd, replaced);
}
static void myTextFieldSetPlaceholder(id self, SEL cmd, NSString *text) {
    if (!s_origTextFieldSetPlaceholder) return;
    ((void (*)(id, SEL, NSString *))s_origTextFieldSetPlaceholder)(self, cmd, translateText(text));
}
static void myAlertSetMessage(id self, SEL cmd, NSString *text) {
    if (!s_origAlertSetMessage) return;
    ((void (*)(id, SEL, NSString *))s_origAlertSetMessage)(self, cmd, translateText(text));
}
static void myAlertSetInformative(id self, SEL cmd, NSString *text) {
    if (!s_origAlertSetInformative) return;
    ((void (*)(id, SEL, NSString *))s_origAlertSetInformative)(self, cmd, translateText(text));
}

static BOOL safeBundleKey(NSString *key) {
    static NSSet *safe = nil;
    if (!safe) safe = [NSSet setWithArray:@[@"Loader:", @"Loader", @"Options",
                                          @"FAT archive options", @"File:"]];
    return key.length && [safe containsObject:key];
}

static NSString *myBundleLocalized(id self, SEL cmd, NSString *key, NSString *value, NSString *table) {
    NSString *raw = value.length ? value : nil;
    NSString *t = raw ? gZhDict[raw] : nil;
    if (!t.length && safeBundleKey(key)) t = gZhDict[key];
    if (t.length) return t;
    if (raw && !containsCJK(raw)) logUntranslated(raw);
    if (!s_origBundleLocalized) return value ?: key;
    return ((NSString *(*)(id, SEL, NSString *, NSString *, NSString *))s_origBundleLocalized)(
        self, cmd, key, value, table);
}

static void installLocalizationHooks(void) {
    loadTranslations();
    hookInstance(objc_getClass("NSMenuItem"), @selector(setTitle:), (IMP)myMenuItemSetTitle,
                 "NSMenuItem setTitle:", &s_origMenuItemSetTitle);
    hookInstance(objc_getClass("NSMenuItem"), @selector(setTitleWithMnemonic:),
                 (IMP)myMenuItemSetTitleWithMnemonic,
                 "NSMenuItem setTitleWithMnemonic:", &s_origMenuItemSetTitleWithMnemonic);
    hookInstance(objc_getClass("NSWindow"), @selector(setTitle:), (IMP)myWindowSetTitle,
                 "NSWindow setTitle:", &s_origWindowSetTitle);
    hookInstance(objc_getClass("NSToolbarItem"), @selector(setLabel:), (IMP)myToolbarSetLabel,
                 "NSToolbarItem setLabel:", &s_origToolbarSetLabel);
    hookInstance(objc_getClass("NSTextField"), @selector(setStringValue:), (IMP)myTextFieldSetString,
                 "NSTextField setStringValue:", &s_origTextFieldSetString);
    hookInstance(objc_getClass("NSTextView"), @selector(setString:), (IMP)myTextViewSetString,
                 "NSTextView setString:", &s_origTextViewSetString);
    hookInstance(objc_getClass("NSTextStorage"), @selector(setAttributedString:),
                 (IMP)myTextStorageSetAttributed, "NSTextStorage setAttributedString:",
                 &s_origTextStorageSetAttributed);
    hookInstance(objc_getClass("NSTextField"), @selector(setAttributedStringValue:),
                 (IMP)myTextFieldSetAttributed, "NSTextField setAttributedStringValue:",
                 &s_origTextFieldSetAttributed);
    hookInstance(objc_getClass("NSTextField"), @selector(setPlaceholderString:), (IMP)myTextFieldSetPlaceholder,
                 "NSTextField setPlaceholderString:", &s_origTextFieldSetPlaceholder);
    hookInstance(objc_getClass("NSAlert"), @selector(setMessageText:), (IMP)myAlertSetMessage,
                 "NSAlert setMessageText:", &s_origAlertSetMessage);
    hookInstance(objc_getClass("NSAlert"), @selector(setInformativeText:), (IMP)myAlertSetInformative,
                 "NSAlert setInformativeText:", &s_origAlertSetInformative);
    hookInstance(objc_getClass("NSBundle"), @selector(localizedStringForKey:value:table:),
                 (IMP)myBundleLocalized, "NSBundle localizedStringForKey:value:table:",
                 &s_origBundleLocalized);
}

static void localizeMenu(NSMenu *menu) {
    if (menu.title.length) menu.title = translateText(menu.title);
    for (NSMenuItem *item in menu.itemArray) {
        item.title = translateText(item.title);
        if (item.submenu) localizeMenu(item.submenu);
    }
}

// Walk the view tree to translate NIB-bound text that are set without going through setter hooks.
// Only exact dictionary matches are translated, avoiding dynamic data such as addresses.
static void localizeViewTree(NSView *view) {
    if (!view) return;
    if ([view isKindOfClass:objc_getClass("NSBox")]) {
        NSBox *box = (NSBox *)view;
        NSString *t = translateText(box.title);
        if (t != box.title) box.title = t;
    }
    if ([view isKindOfClass:objc_getClass("NSTextField")]) {
        NSTextField *field = (NSTextField *)view;
        NSString *t = translateText(field.stringValue);
        if (t != field.stringValue) field.stringValue = t;
        NSString *p = translateText(field.placeholderString);
        if (p != field.placeholderString) field.placeholderString = p;
    }
    if ([view isKindOfClass:objc_getClass("NSButton")]) {
        NSButton *btn = (NSButton *)view;
        NSString *t = translateText(btn.title);
        if (t != btn.title) btn.title = t;
    }
    if ([view isKindOfClass:objc_getClass("NSTableView")]) {
        for (NSTableColumn *col in ((NSTableView *)view).tableColumns) {
            // Table headers may live in column.title or headerCell.stringValue; handle both.
            NSString *ct = translateText(col.title);
            if (ct != col.title) col.title = ct;
            NSCell *hdr = col.headerCell;
            if ([hdr isKindOfClass:objc_getClass("NSCell")]) {
                NSString *t = translateText(hdr.stringValue);
                if (t != hdr.stringValue) hdr.stringValue = t;
            }
        }
    }
    for (NSView *sub in view.subviews) localizeViewTree(sub);
}

static void localizeExistingUI(void) {
    if (NSApp.mainMenu) localizeMenu(NSApp.mainMenu);
    for (NSWindow *win in NSApp.windows) localizeViewTree(win.contentView);
}

// ---------------------------------------------------------------------------
