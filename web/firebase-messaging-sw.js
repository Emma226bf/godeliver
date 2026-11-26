// Service worker Firebase Cloud Messaging — notifications push sur la version web.
// À placer dans le dossier web/ (copié tel quel dans build/web au build).
importScripts('https://www.gstatic.com/firebasejs/10.13.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.13.2/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyAADU7jVUKMkFTBsfLuEayRf_XUPmFF-38',
  appId: '1:574546340522:web:9dee9518c7fa17a1d67ed3',
  messagingSenderId: '574546340522',
  projectId: 'godeliver-62d6e',
  authDomain: 'godeliver-62d6e.firebaseapp.com',
  storageBucket: 'godeliver-62d6e.firebasestorage.app',
});

const messaging = firebase.messaging();

// Notification reçue quand l'onglet GoDeliver est fermé ou en arrière-plan.
messaging.onBackgroundMessage((message) => {
  const n = message.notification || {};
  const data = message.data || {};
  self.registration.showNotification(n.title || data.title || 'GoDeliver', {
    body: n.body || data.body || '',
    icon: '/icons/Icon-192.png',
    badge: '/icons/Icon-192.png',
    data: data,
  });
});

// Clic sur la notification : ouvre (ou ramène au premier plan) GoDeliver.
self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then((liste) => {
      for (const c of liste) {
        if ('focus' in c) return c.focus();
      }
      return clients.openWindow('/');
    })
  );
});
