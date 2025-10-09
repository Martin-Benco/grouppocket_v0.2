// ===== GROUP POCKET V2 SCRIPT =====
console.log('🚀 GroupPocket V2 Script.js načítaný!');

// Globálne premenné
let currentPage = 'quick-split';
let currentUsername = 'Kristína';

// QuickSplit data
let quickSplitData = {
    amount: 0,
    participants: [
        { name: 'Martin (ty)', selected: true, amount: 0 },
        { name: 'Kristína', selected: true, amount: 0 },
        { name: 'Jozef', selected: false, amount: 0 }
    ],
    payer: 'Martin',
    splitItems: []
};

document.addEventListener('DOMContentLoaded', () => {
    console.log('📄 DOM načítaný, inicializujem aplikáciu V2...');
    
    // Inicializácia navigácie
    initializeNavigation();
    
    // Inicializácia stránok
    initializePages();
    
    // Spusti animované demo pre input sumy
    startAmountTypingAnimation();
    
    // Skontroluj či používateľ prichádza cez zdieľaný link
    handleJoinViaLink();

    console.log('✅ Aplikácia V2 inicializovaná!');
});

// ===== NAVIGÁCIA =====

function initializeNavigation() {
    const navTabs = document.querySelectorAll('.nav-tab');
    
    navTabs.forEach(tab => {
        tab.addEventListener('click', (e) => {
            e.preventDefault();
            const pageId = tab.getAttribute('data-page');
            switchToPage(pageId);
        });
    });
}

function switchToPage(pageId) {
    console.log('🔄 Prepínam na stránku:', pageId);
    
    // Aktualizuj aktívnu navigačnú záložku
    document.querySelectorAll('.nav-tab').forEach(tab => {
        tab.classList.remove('active');
    });
    document.querySelector(`[data-page="${pageId}"]`).classList.add('active');
    
    // Získaj aktuálnu a novú stránku
    const currentPageElement = document.querySelector('.page.active');
    const newPageElement = document.getElementById(`${pageId}-page`);
    
    if (!newPageElement || newPageElement === currentPageElement) {
            return;
    }
    
    // Urči smer animácie
    const pages = ['quick-split', 'pockets', 'account'];
    const currentIndex = pages.indexOf(currentPage);
    const newIndex = pages.indexOf(pageId);
    
    if (newIndex > currentIndex) {
        // Ideme doprava - nová stránka prichádza z prava
        newPageElement.classList.add('next');
        newPageElement.classList.remove('prev');
        } else {
        // Ideme doľava - nová stránka prichádza z ľava
        newPageElement.classList.add('prev');
        newPageElement.classList.remove('next');
    }
    
    // Spusti animáciu
    setTimeout(() => {
        if (currentPageElement) {
            currentPageElement.classList.remove('active');
            if (newIndex > currentIndex) {
                currentPageElement.classList.add('prev');
        } else {
                currentPageElement.classList.add('next');
            }
        }
        
        newPageElement.classList.add('active');
        newPageElement.classList.remove('prev', 'next');
        
        currentPage = pageId;
        console.log('✅ Stránka prepnutá na:', pageId);
    }, 10);
}

// ===== INICIALIZÁCIA STRÁNOK =====

function initializePages() {
    // QuickSplit stránka
    initializeQuickSplitPage();
    
    // Pockets stránka
    initializePocketsPage();
    
    // Account stránka
    initializeAccountPage();
}

function initializeQuickSplitPage() {
    console.log('⚡ Inicializujem QuickSplit stránku');
    
    // Event listenery pre QuickSplit
    const payButton = document.querySelector('.pay-button');
    const shareButton = document.querySelector('.share-button');
    const amountInput = document.getElementById('amountInputAnimated');
    const splitItemsField = document.querySelector('.split-items-field');
    const editButton = document.querySelector('.edit-button');
    const payerField = document.querySelector('.payer-field');
    const scanReceiptBtn = document.getElementById('scanReceiptBtn');
    
    // Inicializácia účastníkov
    initializeParticipants();
    
    // Inicializácia platiča
    initializePayer();
    
    if (payButton) {
        payButton.addEventListener('click', () => {
            console.log('💰 Klik na Zaplatiť');
            handlePayment();
        });
    }
    
    if (shareButton) {
        shareButton.addEventListener('click', () => {
            console.log('📤 Klik na Zdieľať QuickSplit');
            handleShare();
        });
    }
    
    if (splitItemsField) {
        splitItemsField.addEventListener('click', () => {
            console.log('📝 Klik na Rozdeliť na položky');
            showSplitItemsModal();
        });
    }
    
    if (editButton) {
        editButton.addEventListener('click', () => {
            console.log('✏️ Klik na Upraviť účastníkov');
            showParticipantsModal();
        });
    }
    
    if (payerField) {
        payerField.addEventListener('click', () => {
            console.log('👤 Klik na výber platiča');
            showPayerModal();
        });
    }
    
    if (scanReceiptBtn) {
        scanReceiptBtn.addEventListener('click', () => {
            console.log('📷 Klik na Naskenuj bloček');
            handleReceiptScan();
        });
    }

    if (amountInput) {
        const lockCaret = (el) => {
            const v = el.value || '';
            const pos = Math.max(0, v.length - 1);
            el.setSelectionRange(pos, pos);
        };

        // Keď používateľ začne písať, zastav animáciu a prepni na bielu
        amountInput.addEventListener('input', (e) => {
            amountInput.classList.add('filled');
            amountInput.classList.remove('animating');
            
            // Sanitizácia: povoliť iba čísla a 1 desatinný oddeľovač
            let raw = e.target.value.replace(/€/g, '');
            raw = raw.replace(',', '.');
            raw = raw.replace(/[^0-9.]/g, '');
            // povoliť len jednu bodku
            const parts = raw.split('.');
            if (parts.length > 2) {
                raw = parts[0] + '.' + parts.slice(1).join('').replace(/\./g, '');
            }
            // nastav späť s €
            e.target.value = (raw || '') + '€';
            
            // Nastav kurzor pred €
            lockCaret(e.target);
            
            // Aktualizuj sumu a prepočítaj
            handleAmountChange();
        });

        amountInput.addEventListener('focus', (e) => {
            amountInput.classList.add('filled');
            amountInput.classList.remove('animating');
            
            // Nastav kurzor pred €
            lockCaret(e.target);
        });

        // Validácia kláves: len čísla, jeden oddeľovač, blokuj mazanie €
        amountInput.addEventListener('keydown', (e) => {
            const value = e.target.value;
            const cursorPos = e.target.selectionStart;
            const len = value.length;

            // caret nikdy za €
            if (cursorPos === len) lockCaret(e.target);

            // Povolené navigačné
            if (['Tab','ArrowLeft','ArrowRight','ArrowUp','ArrowDown','Home','End'].includes(e.key)) {
                // Ak by šiel za €, vráť späť
                setTimeout(() => lockCaret(e.target), 0);
            return;
        }
        
            // Backspace: povoliť, pokiaľ nie sme priamo za začiatkom a nemažeme €
            if (e.key === 'Backspace') {
                if (cursorPos <= 0) return; // nič
                // na pozícii pred € je OK, nemaže znak €
                return; // povolené
            }

            // Delete: ak by mazal €, zablokuj
            if (e.key === 'Delete') {
                if (cursorPos >= len - 1) {
                    e.preventDefault();
                    return;
                }
                return; // inak povolené
            }

            // Čísla
            if (/^[0-9]$/.test(e.key)) return;
            // Desatinný oddeľovač: len jeden
            if (e.key === '.' || e.key === ',') {
                if (value.includes('.')) { e.preventDefault(); return; }
                // nahradíme za bodku počas input eventu
                    return;
                }
                
            // Iné znaky zamietni
            e.preventDefault();
        });

        // Po kliknutí alebo uvoľnení myši uzamkni caret pred €
        amountInput.addEventListener('click', (e) => lockCaret(e.target));
        amountInput.addEventListener('mouseup', (e) => {
            setTimeout(() => lockCaret(e.target), 0);
        });
        amountInput.addEventListener('keyup', (e) => lockCaret(e.target));
        amountInput.addEventListener('select', (e) => lockCaret(e.target));
    }
}

function initializePocketsPage() {
    console.log('👛 Inicializujem Pockets stránku');
    
    // Event listener pre pridanie nového pocketu
    const addPocketButton = document.querySelector('.add-pocket-button');
    
    if (addPocketButton) {
        addPocketButton.addEventListener('click', () => {
            console.log('➕ Klik na pridanie pocketu');
            // TODO: Implementovať pridanie pocketu
            alert('Funkcia pridania pocketu bude implementovaná v ďalšej verzii');
        });
    }
    
    // Event listenery pre pocket karty
    const pocketCards = document.querySelectorAll('.pocket-card');
    pocketCards.forEach(card => {
        card.addEventListener('click', () => {
            console.log('👛 Klik na pocket kartu');
            // TODO: Implementovať otvorenie pocketu
            alert('Funkcia otvorenia pocketu bude implementovaná v ďalšej verzii');
        });
    });
}

function initializeAccountPage() {
    console.log('👤 Inicializujem Account stránku');
    
    // Event listenery pre edit tlačidlá
    const editButtons = document.querySelectorAll('.edit-button');
    editButtons.forEach(button => {
        button.addEventListener('click', () => {
            console.log('✏️ Klik na edit');
            // TODO: Implementovať edit
            alert('Funkcia editovania bude implementovaná v ďalšej verzii');
        });
    });
    
    // Event listener pre toggle switch
    const toggleSwitch = document.querySelector('.toggle-switch');
    if (toggleSwitch) {
        toggleSwitch.addEventListener('click', () => {
            console.log('🔄 Klik na toggle switch');
            toggleSwitch.classList.toggle('active');
        });
    }
    
    // Event listenery pre other sekciu
    const otherItems = document.querySelectorAll('.other-item');
    otherItems.forEach(item => {
        item.addEventListener('click', () => {
            const text = item.querySelector('.other-text').textContent;
            console.log('🔧 Klik na:', text);
            
            if (text.includes('Odhlásiť sa')) {
                if (confirm('Naozaj sa chceš odhlásiť?')) {
                    alert('Funkcia odhlásenia bude implementovaná v ďalšej verzii');
                }
            } else if (text.includes('Zmazať účet')) {
                if (confirm('Naozaj chceš zmazať účet? Táto akcia je nevratná!')) {
                    alert('Funkcia mazania účtu bude implementovaná v ďalšej verzii');
                }
            } else {
                alert('Funkcia bude implementovaná v ďalšej verzii');
            }
        });
    });
}

// ===== POMOCNÉ FUNKCIE =====

function formatMoney(amount) {
    const num = Number(amount);
    if (!isFinite(num)) return '0.00';
    return num.toFixed(2);
}

function showNotification(message, type = 'info') {
    console.log(`📢 Notifikácia (${type}):`, message);
    // TODO: Implementovať notifikácie
}

// ===== RESPONSIVE DESIGN =====

function handleResize() {
    const container = document.querySelector('.container');
    if (window.innerWidth < 375) {
        container.style.maxWidth = '100%';
    } else {
        container.style.maxWidth = '375px';
    }
}

window.addEventListener('resize', handleResize);
handleResize(); // Inicializácia

// ===== TOUCH EVENTS PRE MOBILNÉ ZARIADENIA =====

let touchStartX = 0;
let touchEndX = 0;
let isAnimating = false;

document.addEventListener('touchstart', (e) => {
    if (isAnimating) return;
    touchStartX = e.changedTouches[0].screenX;
});

document.addEventListener('touchend', (e) => {
    if (isAnimating) return;
    touchEndX = e.changedTouches[0].screenX;
    handleSwipe();
});

function handleSwipe() {
    const swipeThreshold = 50;
    const swipeDistance = touchEndX - touchStartX;
    
    if (Math.abs(swipeDistance) > swipeThreshold) {
        isAnimating = true;
        
        if (swipeDistance > 0) {
            // Swipe doprava - predchádzajúca stránka
            switchToPreviousPage();
        } else {
            // Swipe doľava - ďalšia stránka
            switchToNextPage();
        }
        
        // Resetuj animačný flag po dokončení animácie
        setTimeout(() => {
            isAnimating = false;
        }, 300);
    }
}

function switchToPreviousPage() {
    const pages = ['quick-split', 'pockets', 'account'];
    const currentIndex = pages.indexOf(currentPage);
    const previousIndex = currentIndex > 0 ? currentIndex - 1 : pages.length - 1;
    switchToPage(pages[previousIndex]);
}

function switchToNextPage() {
    const pages = ['quick-split', 'pockets', 'account'];
    const currentIndex = pages.indexOf(currentPage);
    const nextIndex = currentIndex < pages.length - 1 ? currentIndex + 1 : 0;
    switchToPage(pages[nextIndex]);
}

// ===== QUICKSPLIT FUNKCIE =====

function initializeParticipants() {
    console.log('👥 Inicializujem účastníkov');
    updateParticipantsDisplay();
}

function initializePayer() {
    console.log('👤 Inicializujem platiča');
    updatePayerDisplay();
}

function updateParticipantsDisplay() {
    const participantsCard = document.querySelector('.participants-card');
    if (!participantsCard) return;
    
    // Aktualizuj zobrazenie účastníkov
    const participantItems = participantsCard.querySelectorAll('.participant-item');
    participantItems.forEach((item, index) => {
        if (quickSplitData.participants[index]) {
            const participant = quickSplitData.participants[index];
            const nameSpan = item.querySelector('.participant-name');
            const checkIcon = item.querySelector('.participant-check');
            const unselectedDiv = item.querySelector('.participant-unselected');
            const amountSpan = item.querySelector('.participant-amount');
            
            if (nameSpan) nameSpan.textContent = participant.name;
            if (amountSpan) amountSpan.textContent = formatMoney(participant.amount) + ' €';
            
            if (participant.selected) {
                if (checkIcon) checkIcon.style.display = 'block';
                if (unselectedDiv) unselectedDiv.style.display = 'none';
            } else {
                if (checkIcon) checkIcon.style.display = 'none';
                if (unselectedDiv) unselectedDiv.style.display = 'block';
            }
        }
    });
    
    // Aktualizuj súčet
    updateSplitSum();
}

function updatePayerDisplay() {
    const payerField = document.querySelector('.payer-field span');
    if (payerField) {
        payerField.textContent = quickSplitData.payer;
    }
}

function updateSplitSum() {
    const splitSum = document.querySelector('.split-sum');
    if (splitSum) {
        const totalAmount = quickSplitData.amount;
        splitSum.textContent = `sumu ${formatMoney(totalAmount)} €`;
    }
}

function calculateAmounts() {
    const selectedParticipants = quickSplitData.participants.filter(p => p.selected);
    const amountPerPerson = selectedParticipants.length > 0 ? quickSplitData.amount / selectedParticipants.length : 0;
    
    quickSplitData.participants.forEach(participant => {
        participant.amount = participant.selected ? amountPerPerson : 0;
    });
    
    updateParticipantsDisplay();
}

function showParticipantsModal() {
    const modal = createModal('Upraviť účastníkov', `
        <div class="participants-modal-content">
            <div class="add-participant">
                <input type="text" id="newParticipantName" placeholder="Meno účastníka" class="participant-input">
                <button id="addParticipantBtn" class="add-participant-btn">Pridať</button>
            </div>
            <div class="participants-list">
                ${quickSplitData.participants.map((participant, index) => `
                    <div class="participant-modal-item">
                        <label class="participant-checkbox">
                            <input type="checkbox" ${participant.selected ? 'checked' : ''} data-index="${index}">
                            <span>${participant.name}</span>
                        </label>
                        <button class="remove-participant-btn" data-index="${index}">×</button>
                    </div>
                `).join('')}
            </div>
        </div>
    `);
    
    // Event listenery pre modal
    const addBtn = modal.querySelector('#addParticipantBtn');
    const nameInput = modal.querySelector('#newParticipantName');
    const checkboxes = modal.querySelectorAll('input[type="checkbox"]');
    const removeBtns = modal.querySelectorAll('.remove-participant-btn');
    
    addBtn.addEventListener('click', () => {
        const name = nameInput.value.trim();
        if (name) {
            quickSplitData.participants.push({ name, selected: true, amount: 0 });
            nameInput.value = '';
            closeModal();
            showParticipantsModal(); // Znovu otvor modal s aktualizovaným zoznamom
        }
    });
    
    nameInput.addEventListener('keypress', (e) => {
        if (e.key === 'Enter') {
            addBtn.click();
        }
    });
    
    checkboxes.forEach(checkbox => {
        checkbox.addEventListener('change', (e) => {
            const index = parseInt(e.target.dataset.index);
            quickSplitData.participants[index].selected = e.target.checked;
            calculateAmounts();
        });
    });
    
    removeBtns.forEach(btn => {
        btn.addEventListener('click', (e) => {
            const index = parseInt(e.target.dataset.index);
            if (quickSplitData.participants.length > 1) {
                quickSplitData.participants.splice(index, 1);
                closeModal();
                showParticipantsModal();
            }
        });
    });
}

function showPayerModal() {
    const modal = createModal('Kto platil?', `
        <div class="payer-modal-content">
            ${quickSplitData.participants.map((participant, index) => `
                <div class="payer-option ${participant.name === quickSplitData.payer ? 'selected' : ''}" data-name="${participant.name}">
                    ${participant.name}
                </div>
            `).join('')}
        </div>
    `);
    
    const payerOptions = modal.querySelectorAll('.payer-option');
    payerOptions.forEach(option => {
        option.addEventListener('click', () => {
            quickSplitData.payer = option.dataset.name;
            closeModal();
            updatePayerDisplay();
        });
    });
}

function showSplitItemsModal() {
    const modal = createModal('Rozdeliť na položky', `
        <div class="split-items-modal-content">
            <div class="add-item">
                <input type="text" id="itemName" placeholder="Názov položky" class="item-input">
                <input type="number" id="itemAmount" placeholder="Suma" step="0.01" class="amount-input">
                <button id="addItemBtn" class="add-item-btn">Pridať</button>
            </div>
            <div class="items-list">
                ${quickSplitData.splitItems.map((item, index) => `
                    <div class="item-modal-item">
                        <span class="item-name">${item.name}</span>
                        <span class="item-amount">${formatMoney(item.amount)} €</span>
                        <button class="remove-item-btn" data-index="${index}">×</button>
                    </div>
                `).join('')}
            </div>
            <div class="total-items">
                <strong>Celkom: ${formatMoney(quickSplitData.splitItems.reduce((sum, item) => sum + item.amount, 0))} €</strong>
            </div>
        </div>
    `);
    
    const addBtn = modal.querySelector('#addItemBtn');
    const nameInput = modal.querySelector('#itemName');
    const amountInput = modal.querySelector('#itemAmount');
    const removeBtns = modal.querySelectorAll('.remove-item-btn');
    
    addBtn.addEventListener('click', () => {
        const name = nameInput.value.trim();
        const amount = parseFloat(amountInput.value);
        if (name && amount > 0) {
            quickSplitData.splitItems.push({ name, amount });
            nameInput.value = '';
            amountInput.value = '';
            closeModal();
            showSplitItemsModal();
        }
    });
    
    removeBtns.forEach(btn => {
        btn.addEventListener('click', (e) => {
            const index = parseInt(e.target.dataset.index);
            quickSplitData.splitItems.splice(index, 1);
            closeModal();
            showSplitItemsModal();
        });
    });
}

function handlePayment() {
    const selectedParticipants = quickSplitData.participants.filter(p => p.selected);
    if (selectedParticipants.length === 0) {
        showNotification('Vyberte aspoň jedného účastníka', 'error');
        return;
    }
    
    if (quickSplitData.amount <= 0) {
        showNotification('Zadajte sumu väčšiu ako 0', 'error');
        return;
    }
    
    // Generuj PayMe linky pre každého účastníka
    const paymentLinks = selectedParticipants.map(participant => {
        const paymeLink = generatePayMeLink(participant.amount, participant.name);
        return {
            name: participant.name,
            amount: participant.amount,
            link: paymeLink
        };
    });
    
    showPaymentModal(paymentLinks);
}

function handleShare() {
    const selectedParticipants = quickSplitData.participants.filter(p => p.selected);
    if (selectedParticipants.length === 0) {
        showNotification('Vyberte aspoň jedného účastníka', 'error');
        return;
    }
    
    if (quickSplitData.amount <= 0) {
        showNotification('Zadajte sumu väčšiu ako 0', 'error');
        return;
    }
    
    // Vytvor zdieľateľný link
    const shareData = {
        amount: quickSplitData.amount,
        participants: selectedParticipants,
        payer: quickSplitData.payer,
        timestamp: Date.now()
    };
    
    const shareLink = generateShareLink(shareData);
    showShareModal(shareLink);
}

function generatePayMeLink(amount, recipient) {
    // PayMe link formát
    const encodedAmount = encodeURIComponent(amount.toFixed(2));
    const encodedRecipient = encodeURIComponent(recipient);
    return `https://payme.sk/pay?amount=${encodedAmount}&recipient=${encodedRecipient}`;
}

function generateShareLink(data) {
    // Vytvor unikátny ID pre zdieľanie
    const shareId = Math.random().toString(36).substr(2, 9);
    
    // Ulož do Firebase (ak je dostupné)
    if (window.firebaseDB) {
        try {
            const shareRef = window.firebaseCollection(window.firebaseDB, 'shares');
            window.firebaseAddDoc(shareRef, {
                id: shareId,
                data: data,
                createdAt: new Date()
            });
        } catch (error) {
            console.log('Firebase nie je dostupný, používam lokálne uloženie');
        }
    }
    
    // Vytvor URL
    const baseUrl = window.location.origin;
    return `${baseUrl}?share=${shareId}`;
}

function showPaymentModal(paymentLinks) {
    const modal = createModal('Platba', `
        <div class="payment-modal-content">
            <h4>Kliknite na tlačidlo pre platbu:</h4>
            ${paymentLinks.map(link => `
                <div class="payment-link-item">
                    <span class="payment-info">${link.name}: ${formatMoney(link.amount)} €</span>
                    <a href="${link.link}" target="_blank" class="payme-link-btn">Zaplatiť PayMe</a>
                </div>
            `).join('')}
        </div>
    `);
}

function showShareModal(shareLink) {
    const modal = createModal('Zdieľať QuickSplit', `
        <div class="share-modal-content">
            <p>Zdieľajte tento link s účastníkmi:</p>
            <div class="share-link-container">
                <input type="text" value="${shareLink}" readonly class="share-link-input">
                <button id="copyLinkBtn" class="copy-link-btn">Kopírovať</button>
            </div>
        </div>
    `);
    
    const copyBtn = modal.querySelector('#copyLinkBtn');
    const linkInput = modal.querySelector('.share-link-input');
    
    copyBtn.addEventListener('click', () => {
        linkInput.select();
        document.execCommand('copy');
        showNotification('Link skopírovaný do schránky!', 'success');
    });
}

// ===== MODAL FUNKCIE =====

function createModal(title, content) {
    // Odstráň existujúce modály
    const existingModals = document.querySelectorAll('.modal');
    existingModals.forEach(modal => modal.remove());
    
    const modal = document.createElement('div');
    modal.className = 'modal';
    modal.innerHTML = `
        <div class="modal-content">
            <h3>${title}</h3>
            ${content}
            <div class="modal-actions">
                <button class="close-modal-btn">Zavrieť</button>
            </div>
        </div>
    `;
    
    document.body.appendChild(modal);
    
    // Event listener pre zatvorenie
    const closeBtn = modal.querySelector('.close-modal-btn');
    closeBtn.addEventListener('click', () => closeModal());
    
    modal.addEventListener('click', (e) => {
        if (e.target === modal) {
            closeModal();
        }
    });
    
    return modal;
}

function closeModal() {
    const modals = document.querySelectorAll('.modal');
    modals.forEach(modal => modal.remove());
}

function showNotification(message, type = 'info') {
    console.log(`📢 Notifikácia (${type}):`, message);
    
    // Vytvor notifikáciu
    const notification = document.createElement('div');
    notification.className = `notification notification-${type}`;
    notification.textContent = message;
    
    // Štýly pre notifikáciu
    notification.style.cssText = `
        position: fixed;
        top: 20px;
        right: 20px;
        background: ${type === 'error' ? '#EF4444' : type === 'success' ? '#10B981' : '#5E18EA'};
        color: white;
        padding: 12px 20px;
        border-radius: 8px;
        font-size: 14px;
        font-weight: 500;
        z-index: 10000;
        animation: slideInRight 0.3s ease-out;
    `;
    
    document.body.appendChild(notification);
    
    // Odstráň po 3 sekundách
    setTimeout(() => {
        notification.style.animation = 'slideOutRight 0.3s ease-in';
        setTimeout(() => notification.remove(), 300);
    }, 3000);
}

// ===== AMOUNT INPUT HANDLING =====

function handleAmountChange() {
    const amountInput = document.getElementById('amountInputAnimated');
    if (!amountInput) return;
    
    const value = amountInput.value.replace('€', '').trim();
    const amount = parseFloat(value) || 0;
    
    quickSplitData.amount = amount;
    calculateAmounts();
}

console.log('🎯 GroupPocket V2 Script.js načítaný úspešne!');

// ===== AMOUNT TYPING ANIMATION =====

let amountAnimationInterval;
function startAmountTypingAnimation() {
    const input = document.getElementById('amountInputAnimated');
    if (!input) return;

    const samples = ['30', '60', '120', '12.50'];
    let idx = 0;

    function typeText(text, onComplete) {
        input.classList.add('animating');
        input.classList.remove('filled');
        input.value = '€'; // € je vždy na konci
        let i = 0;
        const speed = 160;
        const typer = setInterval(() => {
            input.value = text.slice(0, i + 1) + '€';
            i++;
            if (i >= text.length) {
                clearInterval(typer);
                setTimeout(() => eraseText(onComplete), 1100);
            }
        }, speed);
    }

    function eraseText(onComplete) {
        let current = input.value.replace('€', '');
        const eraser = setInterval(() => {
            current = current.slice(0, -1);
            input.value = current + '€';
            if (current.length === 0) {
                clearInterval(eraser);
                if (onComplete) onComplete();
            }
        }, 80);
    }

    function cycle() {
        if (document.activeElement === input) return; // nepúšťaj pri písaní
        typeText(samples[idx], () => {
            idx = (idx + 1) % samples.length;
            setTimeout(() => { if (document.activeElement !== input) cycle(); }, 400);
        });
    }

    // spusti po krátkej pauze
    setTimeout(cycle, 600);
}

// ===== PRIPOJENIE DO SKUPINY CEST QR/LINK =====

async function handleJoinViaLink() {
    // Získaj URL parametre
    const urlParams = new URLSearchParams(window.location.search);
    const shareId = urlParams.get('share');
    
    if (!shareId) {
        // Žiadny share link, pokračuj normálne
        return;
    }
    
    console.log('🔗 Pripájam sa ku skupine cez link:', shareId);
    
    try {
        // Načítaj dáta skupiny z Firebase
        const groupData = await loadGroupFromFirebase(shareId);
        
        if (!groupData) {
            showNotification('Skupina nebola nájdená', 'error');
            return;
        }
        
        console.log('✅ Skupina načítaná:', groupData);
        
        // Krok 1: Spýtaj sa na prezývku
        const nickname = await askForNickname();
        
        if (!nickname || nickname.trim() === '') {
            showNotification('Prezývka je povinná', 'error');
            return;
        }
        
        // Krok 2: Spýtaj sa či zaplatil niečo za skupinu
        const hasPaid = await askIfPaidForGroup();
        
        let fullName = nickname;
        let iban = '';
        
        // Krok 3: Ak zaplatil, spýtaj sa na celé meno a IBAN
        if (hasPaid) {
            const paymentDetails = await askForPaymentDetails(nickname);
            
            if (!paymentDetails) {
                showNotification('Platobné údaje sú potrebné pre refund', 'error');
                return;
            }
            
            fullName = paymentDetails.fullName;
            iban = paymentDetails.iban;
        }
        
        // Krok 4: Pripoj používateľa do skupiny
        await joinGroup(shareId, {
            nickname: nickname.trim(),
            fullName: fullName.trim(),
            iban: iban,
            hasPaid: hasPaid,
            joinedAt: new Date()
        });
        
        // Krok 5: Načítaj dáta skupiny do QuickSplit
        loadGroupDataToQuickSplit(groupData);
        
        showNotification(`Úspešne si sa pripojil do skupiny ako ${nickname}!`, 'success');
        
        // Odstráň share parameter z URL bez reloadovania stránky
        window.history.replaceState({}, document.title, window.location.pathname);
        
    } catch (error) {
        console.error('❌ Chyba pri pripájaní do skupiny:', error);
        showNotification('Nepodarilo sa pripojiť do skupiny', 'error');
    }
}

async function loadGroupFromFirebase(shareId) {
    if (!window.firebaseDB) {
        console.log('Firebase nie je dostupný');
        return null;
    }
    
    try {
        const sharesRef = window.firebaseCollection(window.firebaseDB, 'shares');
        const q = window.firebaseQuery(sharesRef, window.firebaseWhere('id', '==', shareId));
        const snapshot = await window.firebaseGetDocs(q);
        
        if (snapshot.empty) {
            return null;
        }
        
        const doc = snapshot.docs[0];
        return doc.data().data;
    } catch (error) {
        console.error('Chyba pri načítaní skupiny:', error);
        return null;
    }
}

function askForNickname() {
    return new Promise((resolve) => {
        const modal = createModal('Pripojenie do skupiny', `
            <div class="join-modal-content">
                <p style="color: #ffffff; margin-bottom: 16px; text-align: center;">
                    Zadaj svoju prezývku pre túto skupinu
                </p>
                <input type="text" id="nicknameInput" placeholder="Tvoja prezývka" 
                    class="participant-input" style="width: 100%; margin-bottom: 16px;">
            </div>
        `);
        
        const nicknameInput = modal.querySelector('#nicknameInput');
        const closeBtn = modal.querySelector('.close-modal-btn');
        
        // Zmeň text tlačidla
        closeBtn.textContent = 'Pokračovať';
        
        // Focus na input
        setTimeout(() => nicknameInput.focus(), 100);
        
        // Enter na pokračovanie
        nicknameInput.addEventListener('keypress', (e) => {
            if (e.key === 'Enter') {
                closeBtn.click();
            }
        });
        
        closeBtn.addEventListener('click', () => {
            const value = nicknameInput.value.trim();
            closeModal();
            resolve(value);
        });
    });
}

function askIfPaidForGroup() {
    return new Promise((resolve) => {
        const modal = createModal('Zaplatil si niečo za skupinu?', `
            <div class="payment-question-modal">
                <p style="color: #ffffff; margin-bottom: 24px; text-align: center;">
                    Ak si zaplatil nejaké výdavky za skupinu, zadáš teraz svoje platobné údaje pre prípadný refund.
                </p>
                <div style="display: flex; gap: 12px;">
                    <button id="btnYes" class="payment-answer-btn yes-btn">
                        Áno, zaplatil som
                    </button>
                    <button id="btnNo" class="payment-answer-btn no-btn">
                        Nie, nezaplatil som
                    </button>
                </div>
            </div>
        `);
        
        const btnYes = modal.querySelector('#btnYes');
        const btnNo = modal.querySelector('#btnNo');
        
        // Odstráň pôvodné close tlačidlo
        const originalCloseBtn = modal.querySelector('.close-modal-btn');
        if (originalCloseBtn) {
            originalCloseBtn.style.display = 'none';
        }
        
        btnYes.addEventListener('click', () => {
            closeModal();
            resolve(true);
        });
        
        btnNo.addEventListener('click', () => {
            closeModal();
            resolve(false);
        });
    });
}

function askForPaymentDetails(nickname) {
    return new Promise((resolve) => {
        const modal = createModal('Platobné údaje', `
            <div class="payment-details-modal">
                <p style="color: #ffffff; margin-bottom: 16px; text-align: center;">
                    Zadaj svoje údaje pre prípadný refund výdavkov
                </p>
                <div style="display: flex; flex-direction: column; gap: 12px;">
                    <input type="text" id="fullNameInput" placeholder="Celé meno (meno a priezvisko)" 
                        class="participant-input" value="${nickname}">
                    <input type="text" id="ibanInput" placeholder="IBAN (napr. SK12 3456 7890...)" 
                        class="participant-input">
                    <div id="errorMessage" style="color: #EF4444; font-size: 14px; display: none;"></div>
                </div>
            </div>
        `);
        
        const fullNameInput = modal.querySelector('#fullNameInput');
        const ibanInput = modal.querySelector('#ibanInput');
        const errorMessage = modal.querySelector('#errorMessage');
        const closeBtn = modal.querySelector('.close-modal-btn');
        
        closeBtn.textContent = 'Uložiť';
        
        // Focus na celé meno
        setTimeout(() => fullNameInput.focus(), 100);
        
        closeBtn.addEventListener('click', () => {
            const fullName = fullNameInput.value.trim();
            const iban = ibanInput.value.replace(/\s/g, '').toUpperCase();
            
            // Validácia
            if (!fullName || fullName.length < 3) {
                errorMessage.textContent = 'Zadaj celé meno (min. 3 znaky)';
                errorMessage.style.display = 'block';
                return;
            }
            
            if (!iban.startsWith('SK') || iban.length < 24) {
                errorMessage.textContent = 'Zadaj platný slovenský IBAN (začína SK, min. 24 znakov)';
                errorMessage.style.display = 'block';
                return;
            }
            
            closeModal();
            resolve({ fullName, iban });
        });
    });
}

async function joinGroup(shareId, userData) {
    if (!window.firebaseDB) {
        console.log('Firebase nie je dostupný, používam lokálne uloženie');
        return;
    }
    
    try {
        // Ulož používateľa do Firebase
        const membersRef = window.firebaseCollection(window.firebaseDB, 'groupMembers');
        await window.firebaseAddDoc(membersRef, {
            shareId: shareId,
            ...userData,
            createdAt: new Date()
        });
        
        console.log('✅ Používateľ úspešne pridaný do skupiny');
    } catch (error) {
        console.error('Chyba pri pridávaní používateľa:', error);
        throw error;
    }
}

function loadGroupDataToQuickSplit(groupData) {
    // Načítaj dáta skupiny do QuickSplit
    if (groupData.amount) {
        quickSplitData.amount = groupData.amount;
        const amountInput = document.getElementById('amountInputAnimated');
        if (amountInput) {
            amountInput.value = groupData.amount.toFixed(2) + '€';
            amountInput.classList.add('filled');
            amountInput.classList.remove('animating');
        }
    }
    
    if (groupData.participants && groupData.participants.length > 0) {
        quickSplitData.participants = groupData.participants;
        updateParticipantsDisplay();
    }
    
    if (groupData.payer) {
        quickSplitData.payer = groupData.payer;
        updatePayerDisplay();
    }
    
    calculateAmounts();
}

// ===== RECEIPT SCANNER =====

let cameraStream = null;

function isMobileDevice() {
    // Detekcia mobilného zariadenia
    const hasTouch = 'ontouchstart' in window;
    const hasMobileUA = /Android|webOS|iPhone|iPad|iPod|BlackBerry|IEMobile|Opera Mini/i.test(navigator.userAgent);
    const hasMediaDevices = 'mediaDevices' in navigator && 'getUserMedia' in navigator.mediaDevices;
    
    return (hasTouch || hasMobileUA) && hasMediaDevices;
}

async function handleReceiptScan() {
    console.log('📷 Začínam skenovanie bločku...');
    
    // Kontrola či je mobilné zariadenie
    if (!isMobileDevice()) {
        showDesktopFallback();
        return;
    }
    
    // Skontroluj podporu kamery
    if (!('mediaDevices' in navigator) || !('getUserMedia' in navigator.mediaDevices)) {
        showNotification('Váš prehliadač nepodporuje prístup ku kamere', 'error');
        return;
    }
    
    try {
        // Otvor kameru
        await openCamera();
    } catch (error) {
        console.error('Chyba pri otváraní kamery:', error);
        if (error.name === 'NotAllowedError' || error.name === 'PermissionDeniedError') {
            showCameraPermissionError();
        } else {
            showNotification('Nepodarilo sa otvoriť kameru', 'error');
        }
    }
}

function showDesktopFallback() {
    const modal = createModal('', `
        <div style="text-align: center; padding: 20px;">
            <div style="font-size: 64px; margin-bottom: 16px;">📱</div>
            <h3 style="color: #ffffff; margin-bottom: 12px; font-size: 20px;">
                Táto funkcia funguje len na mobilných zariadeniach :(
            </h3>
            <p style="color: #9CA3AF; font-size: 14px; line-height: 1.6;">
                Otvor si GroupPocket v mobile a skús to znova.
            </p>
        </div>
    `);
}

function showCameraPermissionError() {
    const modal = createModal('', `
        <div style="text-align: center; padding: 20px;">
            <div style="font-size: 64px; margin-bottom: 16px;">📷</div>
            <h3 style="color: #ffffff; margin-bottom: 12px; font-size: 20px;">
                Potrebujeme prístup ku kamere
            </h3>
            <p style="color: #9CA3AF; font-size: 14px; line-height: 1.6; margin-bottom: 16px;">
                Pre skenovanie bločku potrebujeme povolenie na použitie kamery. 
                Povoľ prístup v nastaveniach prehliadača a skús to znova.
            </p>
        </div>
    `);
}

async function openCamera() {
    // Vytvor camera modal
    const cameraModal = document.createElement('div');
    cameraModal.className = 'camera-modal';
    cameraModal.innerHTML = `
        <div class="camera-container">
            <video id="cameraVideo" class="camera-video" autoplay playsinline></video>
            <canvas id="cameraCanvas" class="camera-canvas"></canvas>
            <div class="camera-controls">
                <button class="camera-btn camera-btn-capture" id="captureBtn">
                    📷 Odfotiť bloček
                </button>
                <button class="camera-btn camera-btn-close" id="closeCameraBtn">
                    ✕
                </button>
            </div>
        </div>
    `;
    
    document.body.appendChild(cameraModal);
    
    const video = document.getElementById('cameraVideo');
    const canvas = document.getElementById('cameraCanvas');
    const captureBtn = document.getElementById('captureBtn');
    const closeBtn = document.getElementById('closeCameraBtn');
    
    try {
        // Požiadaj o kameru (zadnú kameru pre mobily)
        cameraStream = await navigator.mediaDevices.getUserMedia({
            video: {
                facingMode: 'environment',
                width: { ideal: 1920 },
                height: { ideal: 1080 }
            }
        });
        
        video.srcObject = cameraStream;
        
        // Capture button
        captureBtn.addEventListener('click', async () => {
            await captureAndProcessReceipt(video, canvas);
            closeCamera(cameraModal);
        });
        
        // Close button
        closeBtn.addEventListener('click', () => {
            closeCamera(cameraModal);
        });
        
    } catch (error) {
        closeCamera(cameraModal);
        throw error;
    }
}

function closeCamera(cameraModal) {
    if (cameraStream) {
        cameraStream.getTracks().forEach(track => track.stop());
        cameraStream = null;
    }
    if (cameraModal && cameraModal.parentNode) {
        cameraModal.remove();
    }
}

async function captureAndProcessReceipt(video, canvas) {
    // Zachyť obrázok z videa
    canvas.width = video.videoWidth;
    canvas.height = video.videoHeight;
    const ctx = canvas.getContext('2d');
    ctx.drawImage(video, 0, 0);
    
    // Konvertuj na blob
    canvas.toBlob(async (blob) => {
        if (!blob) {
            showNotification('Nepodarilo sa odfotiť bloček', 'error');
            return;
        }
        
        // Zobraz processing modal
        showOCRProcessing();
        
        try {
            // Spracuj OCR
            const items = await processReceiptOCR(blob);
            
            // Zavri processing modal
            closeModal();
            
            if (items && items.length > 0) {
                // Zobraz výsledky
                showReceiptItems(items);
            } else {
                showNotification('Ups, nepodarilo sa prečítať bloček. Skús to ešte raz alebo zadaj položky ručne.', 'error');
            }
        } catch (error) {
            console.error('Chyba pri spracovaní OCR:', error);
            closeModal();
            showNotification('Ups, nepodarilo sa prečítať bloček. Skús to ešte raz alebo zadaj položky ručne.', 'error');
        }
    }, 'image/jpeg', 0.9);
}

function showOCRProcessing() {
    const modal = document.createElement('div');
    modal.className = 'modal';
    modal.innerHTML = `
        <div class="ocr-processing">
            <div class="ocr-spinner"></div>
            <div class="ocr-processing-text">Skenujem a čítam položky...</div>
            <div class="ocr-processing-subtext">Chvíľku strpenia</div>
        </div>
    `;
    document.body.appendChild(modal);
}

async function processReceiptOCR(imageBlob) {
    console.log('🔍 Spracúvam OCR...');
    
    // Skontroluj či je Tesseract dostupný
    if (typeof Tesseract === 'undefined') {
        console.error('Tesseract.js nie je načítaný');
        throw new Error('OCR library not loaded');
    }
    
    try {
        // Vytvor URL z blobu
        const imageUrl = URL.createObjectURL(imageBlob);
        
        // Spusti OCR (Tesseract.js)
        const result = await Tesseract.recognize(
            imageUrl,
            'slk', // Slovenský jazyk
            {
                logger: (m) => {
                    if (m.status === 'recognizing text') {
                        console.log(`OCR Progress: ${Math.round(m.progress * 100)}%`);
                    }
                }
            }
        );
        
        URL.revokeObjectURL(imageUrl);
        
        console.log('✅ OCR dokončené');
        console.log('Text:', result.data.text);
        
        // Parsuj text na položky
        const items = parseReceiptText(result.data.text);
        
        return items;
        
    } catch (error) {
        console.error('❌ Chyba OCR:', error);
        throw error;
    }
}

function parseReceiptText(text) {
    console.log('📝 Parsujem text bločku...');
    
    const lines = text.split('\n').filter(line => line.trim().length > 0);
    const items = [];
    
    // Regex pre cenu: číslo s desatinnou bodkou alebo čiarkou na konci riadku
    const priceRegex = /(\d+[.,]\d{2})\s*€?\s*$/;
    
    // Kľúčové slová ktoré chceme preskočiť
    const skipKeywords = ['spolu', 'total', 'subtotal', 'medzisúčet', 'dph', 'vat', 'suma', 'platba', 'hotovosť', 'karta', 'ďakujeme'];
    
    for (const line of lines) {
        const trimmedLine = line.trim().toLowerCase();
        
        // Preskočí sumárne riadky
        if (skipKeywords.some(keyword => trimmedLine.includes(keyword))) {
            continue;
        }
        
        // Hľadaj cenu na konci riadku
        const priceMatch = line.match(priceRegex);
        
        if (priceMatch) {
            // Získaj cenu a názov
            const priceStr = priceMatch[1].replace(',', '.');
            const price = parseFloat(priceStr);
            
            // Získaj názov (všetko pred cenou)
            const name = line.substring(0, line.lastIndexOf(priceMatch[0])).trim();
            
            if (name.length > 2 && price > 0 && price < 1000) {
                items.push({
                    name: name,
                    price: price,
                    selected: true
                });
            }
        }
    }
    
    console.log(`✅ Našiel som ${items.length} položiek`);
    return items;
}

function showReceiptItems(items) {
    const modal = document.createElement('div');
    modal.className = 'modal';
    
    const totalAmount = items.filter(item => item.selected).reduce((sum, item) => sum + item.price, 0);
    
    modal.innerHTML = `
        <div class="receipt-items-container">
            <h3 class="receipt-items-header">Položky z bločku</h3>
            
            <div class="receipt-total">
                <span class="receipt-total-label">Celková suma:</span>
                <span class="receipt-total-amount">${totalAmount.toFixed(2)} €</span>
            </div>
            
            <div class="receipt-items-table" id="receiptItemsTable">
                ${items.map((item, index) => `
                    <div class="receipt-item-row">
                        <div class="receipt-item-name">
                            <input type="text" value="${item.name}" data-index="${index}">
                        </div>
                        <div class="receipt-item-price">${item.price.toFixed(2)} €</div>
                        <input type="checkbox" class="receipt-item-checkbox" ${item.selected ? 'checked' : ''} data-index="${index}">
                    </div>
                `).join('')}
            </div>
            
            <div class="receipt-actions">
                <button class="btn receipt-btn-cancel" id="receiptCancelBtn">Zrušiť</button>
                <button class="btn receipt-btn-retake" id="receiptRetakeBtn">Znova odfotiť</button>
                <button class="btn receipt-btn-confirm" id="receiptConfirmBtn">Použiť</button>
            </div>
        </div>
    `;
    
    document.body.appendChild(modal);
    
    // Event listenery
    const checkboxes = modal.querySelectorAll('.receipt-item-checkbox');
    const nameInputs = modal.querySelectorAll('.receipt-item-name input');
    const totalAmountEl = modal.querySelector('.receipt-total-amount');
    
    // Aktualizuj názov položky
    nameInputs.forEach(input => {
        input.addEventListener('change', (e) => {
            const index = parseInt(e.target.dataset.index);
            items[index].name = e.target.value;
        });
    });
    
    // Aktualizuj výber položky
    checkboxes.forEach(checkbox => {
        checkbox.addEventListener('change', (e) => {
            const index = parseInt(e.target.dataset.index);
            items[index].selected = e.target.checked;
            
            // Prepočítaj celkovú sumu
            const newTotal = items.filter(item => item.selected).reduce((sum, item) => sum + item.price, 0);
            totalAmountEl.textContent = `${newTotal.toFixed(2)} €`;
        });
    });
    
    // Cancel button
    document.getElementById('receiptCancelBtn').addEventListener('click', () => {
        modal.remove();
    });
    
    // Retake button
    document.getElementById('receiptRetakeBtn').addEventListener('click', () => {
        modal.remove();
        handleReceiptScan();
    });
    
    // Confirm button
    document.getElementById('receiptConfirmBtn').addEventListener('click', () => {
        const selectedItems = items.filter(item => item.selected);
        
        if (selectedItems.length === 0) {
            showNotification('Vyber aspoň jednu položku', 'error');
            return;
        }
        
        // Ulož položky do quickSplitData
        quickSplitData.splitItems = selectedItems;
        
        // Nastav celkovú sumu
        const total = selectedItems.reduce((sum, item) => sum + item.price, 0);
        quickSplitData.amount = total;
        
        // Aktualizuj UI
        const amountInput = document.getElementById('amountInputAnimated');
        if (amountInput) {
            amountInput.value = total.toFixed(2) + '€';
            amountInput.classList.add('filled');
            amountInput.classList.remove('animating');
        }
        
        calculateAmounts();
        
        modal.remove();
        showNotification(`Pridaných ${selectedItems.length} položiek za ${total.toFixed(2)} €`, 'success');
    });
}
