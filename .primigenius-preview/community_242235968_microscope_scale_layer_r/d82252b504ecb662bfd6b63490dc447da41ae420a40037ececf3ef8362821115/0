function webappLanguageTarget(frame) {
    try {
        const url = new URL(frame.src);
        const match = url.pathname.match(/^\/plugin-webapp\/([^/]+)\//);
        if (!match || !['http:', 'https:'].includes(url.protocol) ||
            !['127.0.0.1', 'localhost', '[::1]'].includes(url.hostname)) return null;
        return { origin: url.origin, pluginId: decodeURIComponent(match[1]) };
    } catch (_) { return null; }
}

function postWebappLanguage(frame) {
    const target = webappLanguageTarget(frame);
    if (!target || !frame.contentWindow) return;
    try {
        frame.contentWindow.postMessage({
            type: 'primigenius:webapp:language',
            pluginId: target.pluginId,
            lang: currentLang === 'zh' ? 'zh' : 'en'
        }, target.origin);
    } catch (_) {}
}

function broadcastWebappLanguage() {
    document.querySelectorAll('iframe.webapp-iframe').forEach(postWebappLanguage);
}

function bindWebappLanguage(frame) {
    if (!frame) return;
    frame.addEventListener('load', () => postWebappLanguage(frame));
    postWebappLanguage(frame);
}

window.addEventListener('message', event => {
    const data = event.data;
    if (!data || data.type !== 'primigenius:webapp:language:request' ||
        typeof data.pluginId !== 'string') return;
    const frame = Array.from(document.querySelectorAll('iframe.webapp-iframe'))
        .find(item => item.contentWindow === event.source);
    if (!frame) return;
    const target = webappLanguageTarget(frame);
    if (!target || event.origin !== target.origin || data.pluginId !== target.pluginId) return;
    postWebappLanguage(frame);
});
