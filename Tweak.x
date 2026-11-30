// CC11Grid — раскладка Пункта управления как в iOS 11 (сетка 4 колонки)
// iOS 16.x, rootless. Хук в SpringBoard (ControlCenterUI).

#import <UIKit/UIKit.h>

// ---- Параметры сетки (подогнано под iPhone 8, ширина 375pt) ----
static const CGFloat kMargin = 25.0;   // боковые отступы
static const CGFloat kGap    = 16.0;   // промежуток между плитками
static const NSInteger kCols = 4;

typedef struct {
    NSInteger col, row, colSpan, rowSpan;
} CellSpec;

// Размеры/позиции плиток по ключевому слову в moduleIdentifier (в нижнем регистре).
// col,row — позиция, colSpan,rowSpan — ширина и высота в ячейках.
static BOOL specForIdentifier(NSString *ident, CellSpec *out) {
    NSString *s = ident.lowercaseString;

    if ([s containsString:@"nowplaying"] || [s containsString:@"mediacontrols"]) {
        *out = (CellSpec){0, 0, 2, 2}; return YES;   // "Not Playing" 2x2
    }
    if ([s containsString:@"connectivity"]) {
        *out = (CellSpec){2, 0, 2, 2}; return YES;   // Wi-Fi / Bluetooth блок 2x2
    }
    if ([s containsString:@"flashlight"]) {
        *out = (CellSpec){0, 2, 1, 1}; return YES;   // 1x1
    }
    if ([s containsString:@"record"] || [s containsString:@"replaykit"]) {
        *out = (CellSpec){1, 2, 1, 1}; return YES;   // запись экрана 1x1
    }
    if ([s containsString:@"display"] || [s containsString:@"brightness"]) {
        *out = (CellSpec){2, 2, 1, 2}; return YES;   // яркость 1x2
    }
    if ([s containsString:@"audio"] || [s containsString:@"volume"] || [s containsString:@"mute"]) {
        *out = (CellSpec){3, 2, 1, 2}; return YES;   // звук 1x2
    }
    if ([s containsString:@"camera"]) {
        *out = (CellSpec){0, 3, 1, 1}; return YES;
    }
    if ([s containsString:@"calculator"]) {
        *out = (CellSpec){1, 3, 1, 1}; return YES;
    }
    if ([s containsString:@"lowpower"]) {
        *out = (CellSpec){0, 4, 2, 2}; return YES;   // Low Power Mode 2x2
    }
    if ([s containsString:@"mirror"]) {
        *out = (CellSpec){2, 4, 1, 1}; return YES;
    }
    if ([s containsString:@"wallet"]) {
        *out = (CellSpec){3, 4, 1, 1}; return YES;
    }
    if ([s containsString:@"orientation"]) {
        *out = (CellSpec){2, 5, 2, 1}; return YES;   // Orientation Lock 2x1
    }
    return NO;
}

// ---- Вспомогательные функции ----
static void collectContainers(UIView *root, NSMutableArray<UIView *> *out) {
    for (UIView *sub in root.subviews) {
        if ([NSStringFromClass(sub.class) containsString:@"ContentModuleContainerView"]) {
            [out addObject:sub];
        } else {
            collectContainers(sub, out);
        }
    }
}

static NSString *moduleIdentifierForView(UIView *v) {
    UIResponder *r = v.nextResponder;
    while (r && ![r isKindOfClass:UIViewController.class]) r = r.nextResponder;
    if (!r) return nil;
    @try {
        id ident = [r valueForKey:@"moduleIdentifier"];
        return [ident isKindOfClass:NSString.class] ? ident : nil;
    } @catch (__unused NSException *e) {
        return nil;
    }
}

static void applyGrid(UIView *root) {
    NSMutableArray<UIView *> *containers = [NSMutableArray array];
    collectContainers(root, containers);
    if (containers.count == 0) return;

    CGFloat width = CGRectGetWidth(root.bounds);
    CGFloat cell = floor((width - 2 * kMargin - (kCols - 1) * kGap) / kCols * 100) / 100;

    CGFloat originY = CGFLOAT_MAX;
    for (UIView *c in containers) originY = MIN(originY, CGRectGetMinY(c.frame));

    for (UIView *c in containers) {
        NSString *ident = moduleIdentifierForView(c);
        if (!ident) continue;

        static NSMutableSet *logged;
        static dispatch_once_t once;
        dispatch_once(&once, ^{ logged = [NSMutableSet set]; });
        if (![logged containsObject:ident]) {   // один раз логируем ID модулей
            [logged addObject:ident];
            NSLog(@"[CC11Grid] module: %@", ident);
        }

        CellSpec sp;
        if (!specForIdentifier(ident, &sp)) continue;

        CGFloat x = kMargin + sp.col * (cell + kGap);
        CGFloat y = originY + sp.row * (cell + kGap);
        CGFloat w = sp.colSpan * cell + (sp.colSpan - 1) * kGap;
        CGFloat h = sp.rowSpan * cell + (sp.rowSpan - 1) * kGap;
        c.frame = CGRectMake(x, y, w, h);
    }
}

// ---- Хук ----
%hook CCUIModuleCollectionViewController
- (void)viewDidLayoutSubviews {
    %orig;
    applyGrid(((UIViewController *)self).view);
}
%end
