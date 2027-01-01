import { Turbo } from '@hotwired/turbo-rails';

import consumer from './consumer';

let subscription = null;
let restored = false;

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
  } else if (signedIn && restored) {
    refresh(); // 「戻る」で開いた画面には、前の数が残っている
  }
  restored = false;
});

document.addEventListener('turbo:visit', (event) => {
  restored = event.detail.action === 'restore';
});

// ベルを押したときに、中身を取りに行く
document.addEventListener('click', (event) => {
  if (event.target.closest('#notification-icon')) refresh();
});

function subscribe() {
  return consumer.subscriptions.create('NotificationChannel', {
    // つながっていない間に届いた分も、つながったときに取り直す
    connected() {
      refresh();
    },
    received() {
      refresh();
      reloadIndex();
    },
  });
}

// ベルの中身と、まだ読んでいない数を、今のものにする
async function refresh() {
  try {
    const response = await fetch('/notifications/latest', {
      headers: { Accept: 'text/vnd.turbo-stream.html' },
    });
    if (!response.ok || response.redirected) return; // ログインが切れている
    Turbo.renderStreamMessage(await response.text());
  } catch (error) {
    console.error('通知を取得できませんでした', error);
  }
}

// 通知の一覧を開いているときは、一覧も読み込み直す
function reloadIndex() {
  const frame = document.getElementById('notifications_index');
  if (!frame) return;
  if (frame.src) frame.reload();
  else frame.src = window.location.href;
}
