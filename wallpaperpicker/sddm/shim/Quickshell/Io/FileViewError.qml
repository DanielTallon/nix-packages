import QtQuick

QtObject {
    enum Error {
        Success,
        Unknown,
        FileNotFound,
        PermissionDenied,
        NotAFile
    }
}
