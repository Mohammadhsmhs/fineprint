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

        var policyLinks = [];
        var seen = {};
        var origin = window.location.origin;
        var keywords = ["cancel", "terms", "refund", "faq", "help", "billing", "subscription", "conditions", "policy"];
        var anchors = document.querySelectorAll("a[href]");
        for (var j = 0; j < anchors.length && policyLinks.length < 3; j++) {
            var a = anchors[j];
            var href = a.href || "";
            if (!href || href.indexOf(origin) !== 0 || seen[href]) continue;
            var label = (a.innerText || "").toLowerCase();
            var lowHref = href.toLowerCase();
            for (var k = 0; k < keywords.length; k++) {
                if (label.indexOf(keywords[k]) !== -1 || lowHref.indexOf(keywords[k]) !== -1) {
                    seen[href] = true;
                    policyLinks.push(href);
                    break;
                }
            }
        }

        var bodyText = document.body ? document.body.innerText : "";
        var combined = modalTexts.length > 0 ? modalTexts.join("\n\n") + "\n\n" + bodyText : bodyText;

        arguments.completionFunction({
            "url": document.URL || "",
            "title": document.title || "",
            "text": combined,
            "policyLinks": policyLinks
        });
    },
    finalize: function(arguments) {}
};
