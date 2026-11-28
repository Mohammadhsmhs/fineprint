var ExtensionPreprocessingJS = {
    run: function(arguments) {
        var modalTexts = [];
        var dialogs = document.querySelectorAll('[role="dialog"], dialog[open], [aria-modal="true"]');
        for (var i = 0; i < dialogs.length; i++) {
            var el = dialogs[i];
            if (el.offsetParent !== null || el.getBoundingClientRect().height > 0) {
                var txt = (el.innerText || "").trim();
                if (txt.length > 0) modalTexts.push(txt);
            }
        }
        var bodyText = document.body ? document.body.innerText : "";
        var combined = modalTexts.length > 0
            ? modalTexts.join("\n\n") + "\n\n" + bodyText
            : bodyText;

        arguments.completionFunction({
            "url": document.URL || "",
            "title": document.title || "",
            "text": combined
        });
    },
    finalize: function(arguments) {}
};
