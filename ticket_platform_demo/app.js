// Ciné Burkina Ticket Booking & Payment Logic

const MOVIES_DATA = [
  {
    id: 'sira',
    title: 'SIRA',
    director: 'Apolline Traoré',
    category: 'fespaco',
    duration: '2h 02m',
    rating: '⭐ 4.9',
    price: 2000,
    priceStr: '2,000 FCFA',
    poster: 'https://images.unsplash.com/photo-1536440136628-849c177e76a1?q=80&w=800&auto=format&fit=crop',
    badge: 'Étalon d\'Argent FESPACO',
    times: ['15h30', '18h30', '21h00']
  },
  {
    id: 'wallay',
    title: 'WALLAY',
    director: 'Berni Goldblat',
    category: 'today',
    duration: '1h 24m',
    rating: '⭐ 4.7',
    price: 2000,
    priceStr: '2,000 FCFA',
    poster: 'https://images.unsplash.com/photo-1485846234645-a62644f84728?q=80&w=800&auto=format&fit=crop',
    badge: 'Drame / Burkinabè',
    times: ['16h00', '19h00']
  },
  {
    id: 'nuit_rois',
    title: 'LA NUIT DES ROIS',
    director: 'Philippe Lacôte',
    category: 'fespaco',
    duration: '1h 33m',
    rating: '⭐ 4.8',
    price: 2500,
    priceStr: '2,500 FCFA',
    poster: 'https://images.unsplash.com/photo-1518173946687-a4c8a383392e?q=80&w=800&auto=format&fit=crop',
    badge: 'Grand Prix Cinéma',
    times: ['18h00', '21h30']
  },
  {
    id: 'trois_lascars',
    title: 'LES 3 LASCARS',
    director: 'Boubakar Diallo',
    category: 'today',
    duration: '1h 30m',
    rating: '⭐ 4.6',
    price: 2000,
    priceStr: '2,000 FCFA',
    poster: 'https://images.unsplash.com/photo-1517604931442-7e0c8ed2963c?q=80&w=800&auto=format&fit=crop',
    badge: 'Comédie Populaire',
    times: ['15h00', '17h30', '20h30']
  },
  {
    id: 'yam_daabo',
    title: 'YAM DAABO',
    director: 'Idrissa Ouédraogo',
    category: 'fespaco',
    duration: '1h 18m',
    rating: '⭐ 5.0',
    price: 1500,
    priceStr: '1,500 FCFA',
    poster: 'https://images.unsplash.com/photo-1440404653325-ab127d49abc1?q=80&w=800&auto=format&fit=crop',
    badge: 'Classique Restauré 4K',
    times: ['14h00', '19h30']
  },
  {
    id: 'avant_premier',
    title: 'L\'AFRIQUE EN SÉRIE',
    director: 'Avant-Première Mondiale',
    category: 'avantpremiere',
    duration: '2h 15m',
    rating: '⭐ 4.9',
    price: 3500,
    priceStr: '3,500 FCFA',
    poster: 'https://images.unsplash.com/photo-1478720568477-152d9b164e26?q=80&w=800&auto=format&fit=crop',
    badge: 'Avant-Première VIP',
    times: ['20h00']
  }
];

// App State
let bookingState = {
  movieTitle: '',
  moviePrice: 2000,
  ticketType: 'Standard',
  selectedSeats: [],
  payMethod: 'Orange Money',
  phone: '+226 70 12 34 56',
  ticketCode: ''
};

let userTicketsCount = 0;

// Initialize on DOM load
document.addEventListener('DOMContentLoaded', () => {
  renderMovies('all');
  initFilterTabs();
  generateSeatMap();

  document.getElementById('btn-guichet-mode').addEventListener('click', openGuichetModal);
});

// Render Movies
function renderMovies(filterCategory) {
  const container = document.getElementById('movies-container');
  container.innerHTML = '';

  const filtered = MOVIES_DATA.filter(m => filterCategory === 'all' || m.category === filterCategory);

  filtered.forEach(m => {
    const card = document.createElement('div');
    card.className = 'movie-card';
    card.innerHTML = `
      <div class="card-poster-wrapper">
        <img src="${m.poster}" alt="${m.title}" class="card-poster">
        <span class="card-badge">${m.badge}</span>
      </div>
      <div class="card-content">
        <h3 class="card-title">${m.title}</h3>
        <div class="card-meta">
          <span>🎬 ${m.director}</span>
          <span>⏱ ${m.duration}</span>
        </div>
        <div class="card-times">
          ${m.times.map(t => `<span class="time-chip">${t}</span>`).join('')}
        </div>
        <div class="card-footer">
          <span class="card-price">${m.priceStr}</span>
          <button class="btn-book" onclick="openBookingModal('${m.title}', '${m.priceStr}', '${m.poster}')">
            🎟 Réserver
          </button>
        </div>
      </div>
    `;
    container.appendChild(card);
  });
}

// Filter Tabs
function initFilterTabs() {
  const tabs = document.querySelectorAll('.tab-btn');
  tabs.forEach(tab => {
    tab.addEventListener('click', (e) => {
      tabs.forEach(t => t.classList.remove('active'));
      e.target.classList.add('active');
      const filter = e.target.getAttribute('data-filter');
      renderMovies(filter);
    });
  });
}

// Modal Control
function openBookingModal(title, priceStr, posterUrl) {
  bookingState.movieTitle = title;
  bookingState.moviePrice = parseInt(priceStr.replace(/[^0-9]/g, '')) || 2000;
  bookingState.selectedSeats = [];
  
  document.getElementById('modal-movie-title').innerText = title;
  document.getElementById('modal-movie-poster').src = posterUrl;
  
  // Reset steps
  goToStep(1);

  document.getElementById('booking-modal').classList.add('open');
}

function closeBookingModal() {
  document.getElementById('booking-modal').classList.remove('open');
}

// Step Switcher
function goToStep(stepNumber) {
  // Hide all steps
  for (let i = 1; i <= 4; i++) {
    document.getElementById(`step-${i}`).classList.remove('active');
    document.getElementById(`step-dot-${i}`).classList.remove('active');
  }

  document.getElementById(`step-${stepNumber}`).classList.add('active');
  for (let i = 1; i <= stepNumber; i++) {
    document.getElementById(`step-dot-${i}`).classList.add('active');
  }

  // Step specific updates
  if (stepNumber === 2) {
    updateSeatsSummary();
  } else if (stepNumber === 3) {
    updatePaymentSummary();
  }
}

// Ticket Type Selection
function selectTicketType(typeName, price, element) {
  document.querySelectorAll('.ticket-type-card').forEach(c => c.classList.remove('active'));
  element.classList.add('active');
  bookingState.ticketType = typeName;
  bookingState.moviePrice = price;
  updateSeatsSummary();
}

// Seat Map Generation
function generateSeatMap() {
  const grid = document.getElementById('seat-map-grid');
  grid.innerHTML = '';
  const rows = ['A', 'B', 'C', 'D'];
  const occupiedList = ['A3', 'A4', 'B6', 'C2', 'D5', 'D6'];

  rows.forEach(row => {
    for (let i = 1; i <= 8; i++) {
      const seatId = `${row}${i}`;
      const seat = document.createElement('div');
      seat.className = 'seat';
      seat.innerText = seatId;

      if (occupiedList.includes(seatId)) {
        seat.classList.add('occupied');
      } else {
        seat.addEventListener('click', () => toggleSeat(seatId, seat));
      }
      grid.appendChild(seat);
    }
  });
}

function toggleSeat(seatId, element) {
  if (element.classList.contains('selected')) {
    element.classList.remove('selected');
    bookingState.selectedSeats = bookingState.selectedSeats.filter(s => s !== seatId);
  } else {
    element.classList.add('selected');
    bookingState.selectedSeats.push(seatId);
  }
  updateSeatsSummary();
}

function updateSeatsSummary() {
  const seatsListEl = document.getElementById('selected-seats-list');
  const priceEl = document.getElementById('seats-total-price');
  const btnToPay = document.getElementById('btn-to-pay');

  if (bookingState.selectedSeats.length === 0) {
    seatsListEl.innerText = 'Aucun';
    priceEl.innerText = '0 FCFA';
    btnToPay.disabled = true;
  } else {
    seatsListEl.innerText = bookingState.selectedSeats.join(', ');
    const total = bookingState.selectedSeats.length * bookingState.moviePrice;
    priceEl.innerText = `${total.toLocaleString()} FCFA`;
    btnToPay.disabled = false;
  }
}

// Step 3: Payment
function selectPayMethod(methodName, element) {
  document.querySelectorAll('.pay-card').forEach(c => {
    c.classList.remove('active');
    c.querySelector('.pay-radio').innerText = '';
  });

  element.classList.add('active');
  element.querySelector('.pay-radio').innerText = '✓';
  bookingState.payMethod = methodName;
}

function updatePaymentSummary() {
  const filmEl = document.getElementById('pay-summary-film');
  const seatsEl = document.getElementById('pay-summary-seats');
  const totalEl = document.getElementById('pay-summary-total');
  const promptAmt = document.getElementById('prompt-amount');

  filmEl.innerText = `${bookingState.movieTitle} — (18h30)`;
  seatsEl.innerText = bookingState.selectedSeats.join(', ');

  const total = (bookingState.selectedSeats.length * bookingState.moviePrice) + 100;
  totalEl.innerText = `${total.toLocaleString()} FCFA`;
  promptAmt.innerText = `${total.toLocaleString()} FCFA`;
}

function processPayment() {
  const phone = document.getElementById('cust-phone').value.trim();
  if (!phone) {
    alert('Veuillez entrer votre numéro de téléphone.');
    return;
  }
  bookingState.phone = phone;

  const payBtn = document.getElementById('pay-submit-btn');
  payBtn.disabled = true;
  payBtn.innerHTML = `⏳ Traitement de la transaction avec ${bookingState.payMethod}...`;

  setTimeout(() => {
    payBtn.disabled = false;
    payBtn.innerHTML = `🔒 Valider et Payer Maintenant`;

    // Generate unique code
    const randomCode = 'CB-2026-' + Math.random().toString(36).substring(2, 7).toUpperCase();
    bookingState.ticketCode = randomCode;

    // Populate E-Ticket
    document.getElementById('ticket-film-title').innerText = bookingState.movieTitle;
    document.getElementById('ticket-seats-val').innerText = bookingState.selectedSeats.join(', ');
    document.getElementById('ticket-pay-val').innerText = bookingState.payMethod;

    const total = (bookingState.selectedSeats.length * bookingState.moviePrice) + 100;
    document.getElementById('ticket-price-val').innerText = `${total.toLocaleString()} FCFA`;
    document.getElementById('ticket-code-str').innerText = randomCode;

    // Render QR Code
    renderQRCode(randomCode);

    // Update tickets count badge
    userTicketsCount++;
    document.getElementById('ticket-count').innerText = userTicketsCount;

    goToStep(4);
  }, 1800);
}

function renderQRCode(textData) {
  const qrContainer = document.getElementById('qrcode');
  qrContainer.innerHTML = '';
  if (typeof QRCode !== 'undefined') {
    new QRCode(qrContainer, {
      text: textData,
      width: 140,
      height: 140,
      colorDark: '#000000',
      colorLight: '#ffffff',
      correctLevel: QRCode.CorrectLevel.H
    });
  } else {
    qrContainer.innerText = 'QR CODE: ' + textData;
  }
}

function downloadTicketSimulated() {
  alert(`Ticket PDF ${bookingState.ticketCode} téléchargé avec succès dans votre dossier Téléchargements.`);
}

function shareWhatsApp() {
  const msg = encodeURIComponent(`Mon Billet Ciné Burkina : ${bookingState.movieTitle} (${bookingState.selectedSeats.join(', ')}) - Code: ${bookingState.ticketCode}`);
  window.open(`https://api.whatsapp.com/send?text=${msg}`, '_blank');
}

// Scanner Guichet
function openGuichetModal() {
  document.getElementById('scan-result').style.display = 'none';
  document.getElementById('guichet-modal').classList.add('open');
}

function closeGuichetModal() {
  document.getElementById('guichet-modal').classList.remove('open');
}

function verifyTicketCode() {
  const code = document.getElementById('scan-input-code').value.trim();
  const resBox = document.getElementById('scan-result');
  resBox.style.display = 'block';

  if (code.startsWith('CB-2026-')) {
    resBox.className = 'scan-result-box valid';
    resBox.innerHTML = `
      <h3>✅ BILLET VALIDE — CINÉ BURKINA</h3>
      <p>Code: <strong>${code}</strong></p>
      <p>Film: <strong>SIRA — 18h30</strong> | Sièges: <strong>B4, B5</strong></p>
      <p style="font-size: 0.8rem; margin-top: 0.5rem;">Statut: Entrée autorisée • Statut guichet: [Validé à 18h12]</p>
    `;
  } else {
    resBox.className = 'scan-result-box invalid';
    resBox.innerHTML = `
      <h3>❌ BILLET INVALIDE OU EXPIRÉ</h3>
      <p>Le code <strong>${code}</strong> n'existe pas ou a déjà été contrôlé.</p>
    `;
  }
}
