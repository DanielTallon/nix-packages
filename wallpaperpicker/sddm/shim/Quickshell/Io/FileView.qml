import QtQuick

// Quickshell's FileView, read-only: reads `path` (through XMLHttpRequest,
// which the greeter allows with QML_XHR_ALLOW_FILE_READ=1) and fills the
// JsonAdapter's properties from it. Writes are dropped: the login screen
// never changes the user's files. A missing or empty file is "not found".
Item {
    id: view

    property string path: ""
    property bool watchChanges: false
    property bool blockWrites: false
    property bool blockLoading: false
    property bool printErrors: true
    property bool preload: true
    property QtObject adapter: null

    property string _text: ""
    property bool _completed: false

    signal loaded
    signal loadFailed(int error)
    signal fileChanged
    signal adapterUpdated
    signal saved
    signal saveFailed(int error)

    function text() {
        return _text;
    }

    function data() {
        return _text;
    }

    function setText(text) {
        _text = text;
    }

    function writeAdapter() {}

    function reload() {
        if (path === "")
            return;
        const wanted = path;
        const req = new XMLHttpRequest();
        req.onreadystatechange = () => {
            if (req.readyState !== XMLHttpRequest.DONE || wanted !== view.path)
                return;
            const text = req.responseText ?? "";
            if (text.length === 0) {
                if (view.printErrors)
                    console.warn("FileView: can't read", wanted);
                view.loadFailed(FileViewError.FileNotFound);
                return;
            }
            view._text = text;
            view._fill(text);
            view.loaded();
        };
        req.open("GET", "file://" + wanted);
        req.send();
    }

    function _fill(text) {
        if (adapter === null)
            return;
        let obj;
        try {
            obj = JSON.parse(text);
        } catch (e) {
            console.warn("FileView: not JSON:", path);
            return;
        }
        for (const key in obj) {
            if (key in adapter && typeof adapter[key] !== "function") {
                try {
                    adapter[key] = obj[key];
                } catch (e) {}
            }
        }
    }

    onPathChanged: if (_completed) reload()
    Component.onCompleted: {
        _completed = true;
        reload();
    }
}
