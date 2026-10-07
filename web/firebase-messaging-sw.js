importScripts(
  "https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js"
);

importScripts(
  "https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js"
);

firebase.initializeApp({
  apiKey: "AIzaSyApCXaHYL-34Zlt38PC0vqBY4EH0QuEBEk",
  authDomain: "e-wallet-83260.firebaseapp.com",
  projectId: "e-wallet-83260",
  storageBucket: "e-wallet-83260.firebasestorage.app",
  messagingSenderId: "199321457789",
  appId: "1:199321457789:web:c9e3e647fb8740c7030d14",
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  console.log(
    "[firebase-messaging-sw.js] Background message:",
    payload
  );

  const notificationTitle =
    payload.notification?.title || "E-Wallet";

  const notificationOptions = {
    body:
      payload.notification?.body ||
      "You have a new E-Wallet notification.",

    icon: "/icons/Icon-192.png",

    badge: "/icons/Icon-192.png",

    data: payload.data || {},

    tag:
      payload.data?.transactionId ||
      "ewallet-notification",

    requireInteraction: false,
  };

  self.registration.showNotification(
    notificationTitle,
    notificationOptions
  );
});

self.addEventListener("notificationclick", (event) => {
  event.notification.close();

  const data = event.notification.data || {};

  console.log(
    "[firebase-messaging-sw.js] Notification clicked:",
    data
  );

  event.waitUntil(
    clients.matchAll({
      type: "window",
      includeUncontrolled: true,
    }).then((clientList) => {
      for (const client of clientList) {
        if ("focus" in client) {
          return client.focus();
        }
      }

      if (clients.openWindow) {
        return clients.openWindow("/");
      }

      return null;
    })
  );
});