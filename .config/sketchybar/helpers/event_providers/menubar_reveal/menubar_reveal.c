// menubar_reveal: let macOS's auto-hidden menu bar show over sketchybar.
//
// On macOS 27 the native menu bar is one MenuBarAgent window (layer 25)
// that stays in place while auto-hidden and swallows clicks, so the bar runs
// with topmost=on. That in turn hides the native menu bar when it is
// revealed. This polls the cursor: touching the top edge of a display hides
// sketchybar (the native bar has no background on 27, so the two would draw
// on top of each other); moving below the native bar's height shows it again.
//
// usage: menubar_reveal [native_bar_height=34] [poll_ms=60]
#include <ApplicationServices/ApplicationServices.h>
#include <stdlib.h>
#include <unistd.h>
#include "../sketchybar.h"

static double cursor_y_in_display(void) {
  CGEventRef e = CGEventCreate(NULL);
  if (!e) return 1e9;
  CGPoint p = CGEventGetLocation(e);
  CFRelease(e);
  CGDirectDisplayID did;
  uint32_t n = 0;
  if (CGGetDisplaysWithPoint(p, 1, &did, &n) != kCGErrorSuccess || n == 0)
    return 1e9;
  return p.y - CGDisplayBounds(did).origin.y;
}

int main(int argc, char** argv) {
  double native_h = argc > 1 ? atof(argv[1]) : 34.0;
  useconds_t poll = (argc > 2 ? atoi(argv[2]) : 60) * 1000;

  bool lowered = false;
  for (;;) {
    double y = cursor_y_in_display();
    if (!lowered && y <= 1.0) {
      sketchybar("--bar hidden=on");
      lowered = true;
    } else if (lowered && y > native_h) {
      sketchybar("--bar hidden=off");
      lowered = false;
    }
    usleep(poll);
  }
}
