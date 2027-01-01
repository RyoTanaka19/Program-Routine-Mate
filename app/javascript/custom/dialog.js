// ブラウザの標準の枠（alert・confirm）の代わりに出す、確認とお知らせの画面
// 「はい」にあたるボタンを押すと true、閉じると false を返す
const BUTTON =
  'inline-flex items-center justify-center h-12 px-5 rounded-lg text-sm font-bold focus:outline-none focus:ring-2 focus:ring-offset-2';
const COLORS = {
  green: 'bg-green-700 hover:bg-green-800 text-white focus:ring-green-600',
  red: 'bg-red-600 hover:bg-red-700 text-white focus:ring-red-600',
  white: 'bg-white hover:bg-gray-50 text-gray-700 border border-gray-300 focus:ring-gray-400',
};

export function showDialog({ title, text = '', yes = null, no = '閉じる', danger = false }) {
  const dialog = element('dialog', {
    className:
      'app-dialog m-auto w-11/12 max-w-md rounded-xl bg-white p-6 text-gray-800 shadow-xl whitespace-pre-line',
  });
  dialog.setAttribute('role', 'alertdialog');
  dialog.setAttribute('aria-labelledby', 'app-dialog-title');
  dialog.append(element('h2', { id: 'app-dialog-title', className: 'text-lg font-bold', textContent: title }));

  if (text) {
    dialog.setAttribute('aria-describedby', 'app-dialog-text');
    dialog.append(
      element('p', { id: 'app-dialog-text', className: 'mt-2 text-sm leading-relaxed text-gray-600', textContent: text })
    );
  }

  const buttons = element('div', { className: 'mt-6 flex justify-end gap-3' });
  buttons.append(button(no, yes ? 'white' : 'green', () => dialog.close()));
  if (yes) buttons.append(button(yes, danger ? 'red' : 'green', () => dialog.close('yes')));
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
  dialog.showModal(); // 最初は「閉じる」側が選ばれるので、Enterキーで間違って進まない

  return new Promise((resolve) => {
    dialog.addEventListener('close', () => {
      dialog.remove();
      resolve(dialog.returnValue === 'yes');
    });
  });
}

// 「本当に削除しますか?」なら、ボタンを「削除する」にする
export function confirmDialog(message) {
  const action = message.match(/削除|退会/)?.[0];
  return showDialog({ title: message, yes: action ? `${action}する` : 'はい', no: 'キャンセル', danger: Boolean(action) });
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
