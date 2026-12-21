import QtQuick

// Quickshell's Singleton: a non-visual scope holding child objects. Not an
// Item, so services may declare their own `enabled`, `visible` and so on.
QtObject {
    default property list<QtObject> data
}
