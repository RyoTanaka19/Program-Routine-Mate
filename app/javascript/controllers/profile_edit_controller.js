import { Controller } from '@hotwired/stimulus';

import { openDialog } from '../custom/dialog';
import { formChanged } from '../custom/form_changed';

// マイページで、編集できる項目をいつも1つだけにする
// 別の鉛筆を押したとき、変更がなければ前の項目を閉じ、変更があれば保存するかを確かめる
export default class extends Controller {
  static targets = ['form'];

  connect() {
    this.views = {};
  }

  async open(event) {
    const pencil = event.target.closest('a[data-profile-edit-field]');
    if (!pencil) return;

    const form = this.formTargets.find((target) => this.changed(target));
    if (!form) {
      this.latest = `edit_${pencil.dataset.profileEditField}`; // 前の項目は、次の項目が開いたときに閉じる
      return;
    }

    event.preventDefault();
    event.stopPropagation();
    const answer = await openDialog({
      title: `${form.dataset.label}の内容が変更されています。保存しますか？`,
      text: '保存せずに進むと、この項目の変更は元に戻ります。',
      yes: '保存して次の編集',
      no: '保存せずに次の編集',
      focusYes: true, // Enterキーで、書いた内容が消えないようにする
    });
    if (answer === 'yes') this.saveAndOpen(form, pencil.dataset.profileEditField);
    if (answer === 'no') {
      this.close(form);
      pencil.click();
    }
  }

  // 最後に押した項目だけを残す（続けて押すと、開く順番が入れ替わることがある）
  opened() {
    if (!this.latest) return;
    this.formTargets.filter((form) => form.id !== this.latest).forEach((form) => this.close(form));
  }

  // 保存できたあとに開く項目を、一緒に送る
  saveAndOpen(form, field) {
    form.querySelector('input[name="next"]')?.remove();
    form.append(Object.assign(document.createElement('input'), { type: 'hidden', name: 'next', value: field }));
    form.requestSubmit();
  }

  // 開く前の表示を覚えておく
  remember({ target }) {
    if (!target.querySelector('form')) this.views[target.id] = target.innerHTML;
  }

  // 覚えておいた表示に、その場で戻す（サーバーに取りに行くと、素早く続けて押したときに順番が入れ替わる）
  close(form) {
    const frame = form.closest('turbo-frame');
    const view = this.views[frame.id];
    if (view) {
      frame.innerHTML = view;
      frame.removeAttribute('src');
    } else {
      form.querySelector('[data-profile-edit-cancel]').click(); // 最初から開いていたときは、表示を取りに行く
    }
  }

  // 本人の確認に使う「現在のパスワード」は、変更に数えない（ブラウザが自動で入れることもある）
  changed(form) {
    return formChanged(form, ['user[current_password]']);
  }
}
