const Locks = (() => {
    let T = {};
    let popupTimer = null;
    const code = { open: false, id: null, lock: null, value: '', wheels: [], wheel: 0, busy: false, lockedUntil: 0, timer: null, name: '' };

    const t = (key, fallback) => T[key] || fallback;

    function init(text) {
        T = text || {};
    }

    function popup(msg) {
        const el = $('#popup');
        clearTimeout(popupTimer);

        if (msg.phase === 'hide') {
            el.classList.add('hidden');
            return;
        }

        const lock = msg.lock || 'button';
        const phase = msg.phase || 'working';
        const led = phase === 'granted' ? 'green' : phase === 'denied' ? 'red' : 'amber';
        const status = {
            working: lock === 'fingerprint' || lock === 'eye' ? t('ui_scanning', 'SCANNING') : lock === 'keycard' ? t('ui_swipe', 'SWIPE CARD') : '…',
            granted: t('ui_granted', 'ACCESS'),
            denied: t('ui_denied', 'DENIED'),
        }[phase];

        el.className = `popup ${phase} lock-${lock}`;
        el.innerHTML = `
            <div class="pdev">${Device(lock, { led })}<span class="fx"></span></div>
            <div class="pinfo">
                <small>${esc(msg.name || code.name || '')}</small>
                <b>${esc(status)}</b>
                ${msg.reason ? `<p>${esc(msg.reason)}</p>` : ''}
            </div>`;
        if (msg.name) code.name = msg.name;

        if (phase === 'working') {
            if (lock === 'fingerprint' || lock === 'eye') Sfx.ui('scan', 0.7);
            if (lock === 'keycard') Sfx.ui('swipe', 0.6);
            if (lock === 'button' || lock === 'keypad') Sfx.ui('keypress', 0.8);
        } else if (phase === 'granted') {
            Sfx.ui('granted', 0.8);
            popupTimer = setTimeout(() => el.classList.add('hidden'), 1100);
        } else if (phase === 'denied') {
            Sfx.ui('deny', 0.8);
            popupTimer = setTimeout(() => el.classList.add('hidden'), 2600);
        }
    }

    function lcdText() {
        const left = Math.ceil((code.lockedUntil - Date.now()) / 1000);
        if (left > 0) return `${t('ui_locked_out', 'LOCKED OUT')} ${Math.floor(left / 60)}:${String(left % 60).padStart(2, '0')}`;
        if (code.flash) return code.flash;
        if (!code.value.length) return t('ui_enter_code', 'ENTER CODE');
        return '•'.repeat(code.value.length);
    }

    function renderKeypad() {
        const el = $('#codeScreen');
        const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '*', '0', '#'];
        const led = code.result === 'granted' ? 'green' : code.result === 'denied' || code.lockedUntil > Date.now() ? 'red' : 'amber';
        el.innerHTML = `
            <div class="cs-wrap">
                <div class="cs-name">${esc(code.name)}</div>
                <div class="keypad ${code.result || ''}">
                    <div class="kp-top"><span class="kp-led ${led}"></span><div class="kp-lcd ${code.flash ? 'msg' : ''}">${esc(lcdText())}</div></div>
                    <div class="kp-keys">${keys.map((k) => `<button class="kp-key" data-key="${k}">${k}</button>`).join('')}</div>
                    <span class="kp-screw"></span>
                </div>
                <div class="cs-hint">${esc(code.hint || t('ui_code_hint', 'Type the code, then # or Enter'))}</div>
                <div class="cs-close">${esc(t('ui_close', 'Esc to close'))}</div>
            </div>`;
    }

    function renderPadlock() {
        const el = $('#codeScreen');
        el.innerHTML = `
            <div class="cs-wrap">
                <div class="cs-name">${esc(code.name)}</div>
                <div class="padlock ${code.result || ''}">
                    <div class="pl-shackle"></div>
                    <div class="pl-body">
                        <div class="pl-wheels">${code.wheels.map((d, i) => `
                            <div class="pl-wheel ${i === code.wheel ? 'sel' : ''}" data-wheel="${i}">
                                <button class="pl-arrow up" data-wheel="${i}" data-step="1">▲</button>
                                <div class="pl-digits"><span>${(d + 9) % 10}</span><b>${d}</b><span>${(d + 1) % 10}</span></div>
                                <button class="pl-arrow down" data-wheel="${i}" data-step="-1">▼</button>
                            </div>`).join('')}
                        </div>
                        <div class="pl-status">${esc(code.lockedUntil > Date.now() ? lcdText() : (code.flash || ''))}</div>
                    </div>
                </div>
                <button class="pl-pull">${esc(t('ui_pull', 'Pull'))}</button>
                <div class="cs-hint">${esc(code.hint || t('ui_padlock_hint', 'Scroll or click the wheels, then pull'))}</div>
                <div class="cs-close">${esc(t('ui_close', 'Esc to close'))}</div>
            </div>`;
    }

    function render() {
        if (!code.open) return;
        if (code.lock === 'padlock') renderPadlock(); else renderKeypad();
    }

    function openCode(msg) {
        code.open = true;
        code.id = msg.id;
        code.lock = msg.lock;
        code.name = msg.name || '';
        code.value = '';
        code.flash = '';
        code.hint = '';
        code.result = '';
        code.busy = false;
        code.lockedUntil = 0;
        clearInterval(code.timer);
        code.timer = null;
        code.max = msg.max || 8;
        code.wheels = Array.from({ length: msg.digits || 4 }, () => 0);
        code.wheel = 0;
        $('#popup').classList.add('hidden');
        const el = $('#codeScreen');
        el.className = `code-screen enter lock-${msg.lock}`;
        setTimeout(() => el.classList.remove('enter'), 260);
        render();
    }

    function closeCode() {
        if (!code.open) return;
        code.open = false;
        clearInterval(code.timer);
        code.timer = null;
        $('#codeScreen').className = 'code-screen hidden';
        $('#codeScreen').innerHTML = '';
        nui('lock:close');
    }

    function startLockout(seconds) {
        code.lockedUntil = Date.now() + seconds * 1000;
        clearInterval(code.timer);
        code.timer = setInterval(() => {
            if (Date.now() >= code.lockedUntil) {
                clearInterval(code.timer);
                code.timer = null;
                code.lockedUntil = 0;
                code.result = '';
            }
            render();
        }, 500);
    }

    async function submit() {
        if (!code.open || code.busy || code.lockedUntil > Date.now()) return;
        const value = code.lock === 'padlock' ? code.wheels.join('') : code.value;
        if (!value.length) return;

        code.busy = true;
        const res = await nui('lock:code', { id: code.id, code: value });
        code.busy = false;
        if (!code.open) return;

        if (res && res.ok) {
            code.result = 'granted';
            code.flash = t('ui_granted', 'ACCESS');
            Sfx.ui(code.lock === 'padlock' ? 'shackle' : 'granted', 0.9);
            render();
            setTimeout(closeCode, 800);
            return;
        }

        code.result = 'denied';
        code.value = '';
        Sfx.ui('deny', 0.8);

        if (res && res.reason === 'lockout') {
            code.flash = '';
            code.hint = res.text || '';
            startLockout(res.left || 30);
        } else {
            code.flash = t('ui_denied', 'DENIED');
            code.hint = (res && res.text) || '';
            setTimeout(() => {
                if (!code.open || code.lockedUntil > Date.now()) return;
                code.flash = '';
                code.result = '';
                render();
            }, 1100);
        }
        render();
    }

    function press(key) {
        if (!code.open || code.busy || code.lockedUntil > Date.now()) return;
        code.flash = '';
        code.result = '';
        if (key === '#') { Sfx.ui('keypress'); submit(); return; }
        if (key === '*') { code.value = ''; Sfx.ui('keypress'); render(); return; }
        if (/^\d$/.test(key) && code.value.length < (code.max || 8)) {
            code.value += key;
            Sfx.ui('keypress');
            render();
        }
    }

    function turn(index, step) {
        if (!code.open || code.lockedUntil > Date.now()) return;
        code.wheel = index;
        code.wheels[index] = (code.wheels[index] + step + 10) % 10;
        code.flash = '';
        code.result = '';
        Sfx.ui('click', 0.5);
        render();
    }

    document.addEventListener('click', (e) => {
        if (!code.open) return;
        const key = e.target.closest('.kp-key');
        if (key) { press(key.dataset.key); return; }
        const arrow = e.target.closest('.pl-arrow');
        if (arrow) { turn(Number(arrow.dataset.wheel), Number(arrow.dataset.step)); return; }
        const wheel = e.target.closest('.pl-wheel');
        if (wheel) { code.wheel = Number(wheel.dataset.wheel); render(); return; }
        if (e.target.closest('.pl-pull')) submit();
    });

    document.addEventListener('wheel', (e) => {
        if (!code.open || code.lock !== 'padlock') return;
        const wheel = e.target.closest('.pl-wheel');
        const index = wheel ? Number(wheel.dataset.wheel) : code.wheel;
        turn(index, e.deltaY < 0 ? 1 : -1);
    }, { passive: true });

    document.addEventListener('keydown', (e) => {
        if (!code.open) return;
        if (e.key === 'Escape') { closeCode(); return; }

        if (code.lock === 'padlock') {
            if (code.lockedUntil > Date.now()) return;
            if (e.key === 'ArrowLeft') { code.wheel = Math.max(0, code.wheel - 1); render(); }
            else if (e.key === 'ArrowRight') { code.wheel = Math.min(code.wheels.length - 1, code.wheel + 1); render(); }
            else if (e.key === 'ArrowUp') turn(code.wheel, 1);
            else if (e.key === 'ArrowDown') turn(code.wheel, -1);
            else if (e.key === 'Enter') submit();
            else if (/^\d$/.test(e.key)) {
                code.wheels[code.wheel] = Number(e.key);
                code.wheel = Math.min(code.wheels.length - 1, code.wheel + 1);
                Sfx.ui('click', 0.5);
                render();
            }
            return;
        }

        if (/^\d$/.test(e.key)) press(e.key);
        else if (e.key === 'Backspace') { code.value = code.value.slice(0, -1); code.flash = ''; render(); }
        else if (e.key === 'Enter' || e.key === '#') press('#');
        else if (e.key === '*' || e.key === 'Delete') press('*');
    });

    return { init, popup, openCode, closeCode, isOpen: () => code.open };
})();
