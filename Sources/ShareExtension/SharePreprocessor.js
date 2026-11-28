var ExtensionPreprocessingJS = {
    run: function(arguments) {
        arguments.completionFunction({
            "url": document.URL || "",
            "title": document.title || "",
            "text": document.body ? document.body.innerText : ""
        });
    },
    finalize: function(arguments) {}
};
