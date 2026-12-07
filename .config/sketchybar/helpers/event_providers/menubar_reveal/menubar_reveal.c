// menubar_reveal: share the top of the screen with macOS and Bartender.
//
// On macOS 27 the native menu bar is one MenuBarAgent window (layer 25)
// that stays in place while auto-hidden and swallows clicks, so the bar runs
// with topmost=on. This helper polls the cursor (no permissions needed) and:
//  * top edge of a display  -> hide sketchybar so the native menu bar (which
//    has no background of its own on 27) slides in cleanly; show it again
//    once the cursor is below the native bar's height.
//  * notch of the built-in display -> drop sketchybar below topmost so
//    Bartender's notch panel (same window level) draws on top of it; lift it
//    back once the cursor leaves the panel area.
//
// usage: menubar_reveal [native_bar_height=34] [poll_ms=60]
//                       [notch_half_width=100] [panel_half_width=470]
//                       [panel_height=400]
#include <ApplicationServices/ApplicationServices.h>
#include <stdlib.h>
#include <unistd.h>
#include "../sketchybar.h"

typedef struct { double x, y, w; bool builtin; } cursor_t;

static cursor_t cursor(void) {
  cursor_t c = { 1e9, 1e9, 0, false };
  CGEventRef e = CGEventCreate(NULL);
  if (!e) return c;
  CGPoint p = CGEventGetLocation(e);
  CFRelease(e);
  CGDirectDisplayID did;
  uint32_t n = 0;
  if (CGGetDisplaysWithPoint(p, 1, &did, &n) != kCGErrorSuccess || n == 0)
    return c;
  CGRect b = CGDisplayBounds(did);
  c.x = p.x - b.origin.x;
  c.y = p.y - b.origin.y;
  c.w = b.size.width;
  c.builtin = CGDisplayIsBuiltin(did);  // only the built-in panel has a notch
  return c;
}

static double arg(int argc, char** argv, int i, double def) {
  return argc > i ? atof(argv[i]) : def;
}

int main(int argc, char** argv) {
  double native_h = arg(argc, argv, 1, 34);
  useconds_t poll = (useconds_t)arg(argc, argv, 2, 60) * 1000;
  double notch_hw = arg(argc, argv, 3, 100);
  double panel_hw = arg(argc, argv, 4, 470);
  double panel_h  = arg(argc, argv, 5, 400);

  bool hidden = false, lowered = false;
  for (;;) {
    cursor_t c = cursor();
    double dx = c.x - c.w / 2;
    if (dx < 0) dx = -dx;

    // Native menu bar reveal (top edge, anywhere).
    if (!hidden && c.y <= 1.0) {
      sketchybar("--bar hidden=on");
      hidden = true;
    } else if (hidden && c.y > native_h) {
      sketchybar("--bar hidden=off");
      hidden = false;
    }

    // Bartender notch panel.
    if (!lowered && c.builtin && dx < notch_hw && c.y < native_h) {
      sketchybar("--bar topmost=off");
      lowered = true;
    } else if (lowered && (!c.builtin || dx > panel_hw || c.y > panel_h)) {
      sketchybar("--bar topmost=on");
      lowered = false;
    }
    usleep(poll);
  }
}
