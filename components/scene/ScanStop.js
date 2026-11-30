// Whether the user stopped the scan from a Scan chip, shared by every Orbit
// view of the shell (a .pragma library is loaded once per QML engine). BlueZ
// sees the whole shell as one client, so one view's Stop ends the scan for
// all; this keeps another view that still wants a scan (the desktop widget
// during its 20 s linger) from starting it again. The next start, from any
// view, clears it.
.pragma library

var byUser = false;
