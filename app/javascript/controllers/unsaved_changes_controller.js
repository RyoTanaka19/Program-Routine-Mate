import { Controller } from '@hotwired/stimulus';

import { openDialog } from '../custom/dialog';
import { formChanged } from '../custom/form_changed';

// 書きかけのままほかの画面へ移ろうとしたときに、移ってよいかを確かめる
export default class extends Controller {
  connect() {
    this.leaving = false;
    this.onClick = (event) => this.clicked(event);
    this.onSubmit = (event) => this.submitted(event);
    this.onUnload = (event) => this.unload(event);
    // 読み込み中の印などが先に動かないように、いちばん先に受け取る
    window.addEventListener('click', this.onClick, true);
    window.addEventListener('submit', this.onSubmit, true);
    window.addEventListener('beforeunload', this.onUnload);
  }

  disconnect() {
    window.removeEventListener('click', this.onClick, true);
    window.removeEventListener('submit', this.onSubmit, true);
    window.removeEventListener('beforeunload', this.onUnload);
  }

  async clicked(event) {
    const link = event.target.closest?.('a[href]');
    if (!link || this.passing || !this.changed) return;
    // 新しいタブで開くときや、画面が変わらないときは、書きかけの内容は消えない
    if (event.button !== 0 || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
    if (link.target === '_blank' || link.getAttribute('href').startsWith('#')) return;
    if (link.dataset.turboMethod) return; // ログアウトなどは、送るところ（submitted）で確かめる

    this.stop(event);
    if (!(await this.confirmed())) return;
    this.leaving = true;
    this.pass(() => link.click());
  }

  async submitted(event) {
    const form = event.target;
    if (form === this.element) {
      this.leaving = true; // 保存するときは、確かめない
      return;
    }
    if (this.passing || !this.changed) return;

    this.stop(event);
    const button = event.submitter;
    if (!(await this.confirmed())) return;
    if (form.dataset.turbo === 'false') this.leaving = true; // ページごと移るので、ブラウザの確認は重ねて出さない
    this.pass(() => form.requestSubmit(button));
  }

  // タブを閉じる・読み直すときは、ブラウザが用意した確認を出す
  unload(event) {
    if (!this.leaving && this.changed) event.preventDefault();
  }

  async confirmed() {
    const answer = await openDialog({
      title: '保存されていない変更があります',
      text: 'このページを離れると、入力中の内容は保存されません。移動しますか？',
      yes: '移動する',
      no: 'このページに留まる',
      danger: true,
    });
    return answer === 'yes';
  }

  stop(event) {
    event.preventDefault();
    event.stopImmediatePropagation();
  }

  // 確かめたあとの操作を、もう一度止めないようにする
  pass(action) {
    this.passing = true;
    action();
    this.passing = false;
  }

  get changed() {
    return formChanged(this.element);
  }
}
