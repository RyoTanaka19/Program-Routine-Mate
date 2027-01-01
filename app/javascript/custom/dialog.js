// ブラウザの標準の枠（alert・confirm）の代わりに出す、確認とお知らせの画面
const BUTTON =
  'inline-flex items-center justify-center h-11 px-5 rounded-lg text-sm font-bold whitespace-nowrap focus:outline-none focus:ring-2 focus:ring-offset-2';
const COLORS = {
  green: 'bg-green-700 hover:bg-green-800 text-white focus:ring-green-600',
  red: 'bg-red-600 hover:bg-red-700 text-white focus:ring-red-600',
  white: 'bg-white hover:bg-gray-50 text-gray-700 border border-gray-300 focus:ring-gray-400',
};

// 上から、題名・説明・ボタンの順に、線で区切って並べる（ボタンは右下で、左がやめる、右が進む）
// 右のボタンなら 'yes'、左のボタンなら 'no'、枠の外やEscキーで閉じたときは '' を返す
export function openDialog({ title, text = '', yes = null, no = '閉じる', danger = false, focusYes = false }) {
  const dialog = element('dialog', {
    className:
      'app-dialog m-auto w-11/12 max-w-md rounded-lg bg-white p-0 text-left text-gray-800 shadow-xl whitespace-pre-line',
  });
  dialog.setAttribute('role', 'alertdialog');
  dialog.setAttribute('aria-labelledby', 'app-dialog-title');
  dialog.append(element('h2', { id: 'app-dialog-title', className: 'px-6 py-4 text-base font-bold leading-snug', textContent: title }));

  if (text) {
    dialog.setAttribute('aria-describedby', 'app-dialog-text');
    dialog.append(
      element('p', { id: 'app-dialog-text', className: 'px-6 py-5 border-t border-gray-200 text-sm leading-relaxed text-gray-600', textContent: text })
    );
  }

  const buttons = element('div', { className: 'flex flex-wrap justify-end gap-3 px-6 py-4 border-t border-gray-200' });
  buttons.append(button(no, yes ? 'white' : 'green', () => dialog.close('no')));
  if (yes) buttons.append(button(yes, danger ? 'red' : 'green', () => dialog.close('yes')));
  if (focusYes) buttons.lastChild.autofocus = true;
  dialog.append(buttons);

  // 枠の外を押したときも閉じる
  dialog.addEventListener('click', (event) => {
    if (event.target !== dialog) return;
    const box = dialog.getBoundingClientRect();
    const inside =
      event.clientX >= box.left && event.clientX <= box.right && event.clientY >= box.top && event.clientY <= box.bottom;
    if (!inside) dialog.close();
  });

  document.body.append(dialog);
  dialog.showModal(); // ふつうは「閉じる」側が先に選ばれるので、Enterキーで間違って進まない

  return new Promise((resolve) => {
    dialog.addEventListener('close', () => {
      dialog.remove();
      resolve(dialog.returnValue);
    });
  });
}

// 「はい」にあたるボタンを押すと true、ほかは false を返す
export async function showDialog(options) {
  return (await openDialog(options)) === 'yes';
}

// 「本当に削除しますか?」なら、題名を「削除の確認」、ボタンを「削除する」にする
export function confirmDialog(message) {
  const action = message.match(/削除|退会|ログアウト/)?.[0];
  return showDialog({
    title: action ? `${action}の確認` : '確認',
    text: message,
    yes: action ? `${action}する` : 'はい',
    no: action ? 'キャンセル' : 'いいえ',
    danger: action === '削除' || action === '退会', // 元に戻せない操作だけ赤にする
  });
}

function button(label, color, onClick) {
  const node = element('button', { type: 'button', className: `${BUTTON} ${COLORS[color]}`, textContent: label });
  node.addEventListener('click', onClick);
  return node;
}

function element(tag, properties) {
  return Object.assign(document.createElement(tag), properties);
}

// 開いたまま前の画面に戻ったときに、残らないようにする
document.addEventListener('turbo:before-cache', () => {
  document.querySelectorAll('.app-dialog').forEach((dialog) => dialog.remove());
});

// 画面のHTMLの中に書いたプログラムからも使えるようにする
window.showDialog = showDialog;
