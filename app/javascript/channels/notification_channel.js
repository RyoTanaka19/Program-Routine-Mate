import consumer from './consumer';

let subscription = null;

// ログインしている間だけ、通知を受け取る
// （ログインしても画面全体は読み込み直されないので、画面が変わるたびに確かめる）
document.addEventListener('turbo:load', () => {
  const signedIn = document.getElementById('notification-icon') !== null;

  if (signedIn && !subscription) {
    subscription = subscribe();
  } else if (!signedIn && subscription) {
    subscription.unsubscribe();
    consumer.disconnect();
    subscription = null;
  }
});

function subscribe() {
  return consumer.subscriptions.create('NotificationChannel', {
    received(data) {
      show(data.message);
    },
  });
}

// 届いた通知を、ベルの中に足す（新しいものを上に出し、押すと消える）
function show(message) {
  const notification = document.createElement('button');
  notification.type = 'button';
  notification.className =
    'notification block w-full text-left bg-blue-100 hover:bg-blue-200 p-3 mb-2 rounded';
  notification.textContent = message;
  notification.addEventListener('click', (event) => {
    event.stopPropagation(); // 消したあとも、ベルの中身は開いたままにする
    notification.remove();
    count();
  });

  document.getElementById('notification-area').prepend(notification);
  count();
}

function count() {
  const total = document.querySelectorAll('#notification-area .notification').length;
  document.getElementById('notification-count').textContent = total;
  document.getElementById('notification-empty').classList.toggle('hidden', total > 0);
}
