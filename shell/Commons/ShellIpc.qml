import QtQuick
// Legacy extension panels occasionally declare a ShellIpc target. Auspex's
// extension host does not expose its IPC namespace to third-party code, so
// this is an inert placeholder that keeps those components loadable.
QtObject {
  property string target: ""
}
