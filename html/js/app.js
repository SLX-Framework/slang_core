(function () {
    window.UI = window.UI || {};

    UI.$ = function (sel) { return document.querySelector(sel); };
    UI.$$ = function (sel) { return document.querySelectorAll(sel); };

    UI.escapeHtml = function (str) {
        var div = document.createElement('div');
        div.textContent = str;
        return div.innerHTML;
    };

    UI.formatMoney = function (amount) {
        return '$' + Number(amount).toLocaleString('en-US');
    };

    window.addEventListener('message', function (event) {
        var data = event.data;
        if (!data || !data.action) return;

        if (typeof window.HUD !== 'undefined' && typeof window.HUD.handle === 'function') {
            if (window.HUD.handle(data)) return;
        }

        if (typeof window.MENU !== 'undefined' && typeof window.MENU.handle === 'function') {
            window.MENU.handle(data);
        }
    });
})();
