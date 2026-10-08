function fitScreen() {
    const z = Math.min(window.innerHeight / 1080, window.innerWidth / 1920);
    document.documentElement.style.setProperty('--z', String(Math.max(0.5, z)));
}

window.addEventListener('resize', fitScreen);
fitScreen();

window.addEventListener('message', (event) => {
    const msg = event.data || {};
    switch (msg.action) {
        case 'init':
            Locks.init(msg.text);
            Sfx.configure(msg.sounds || {});
            break;
        case 'sound':
            Sfx.play(msg.name, msg.volume, msg.pan);
            break;
        case 'popup':
            Locks.popup(msg);
            break;
        case 'code':
            Locks.openCode(msg);
            break;
        case 'console':
            Console.open(msg.data);
            break;
        case 'console:hide':
            Console.hide();
            break;
        case 'console:show':
            Console.show(msg);
            break;
        case 'console:state':
            Console.state(msg);
            break;
        default:
            break;
    }
});
