import { Controller } from '@hotwired/stimulus';

import { clearDraft, loadDraft, saveDraft } from '../custom/draft';

// 投稿したときにログインが切れていたら、ログインしたあとに書いた内容を戻す
export default class extends Controller {
  static targets = ['field', 'image', 'restored', 'imageLost'];
  static values = { owner: Number, restore: Boolean };

  connect() {
    if (!this.restoreValue) return;
    const draft = loadDraft();
    clearDraft();
    // ちがう人がログインしたときや、ちがう記録の画面では戻さない
    if (!draft || draft.owner !== this.ownerValue || draft.form !== this.form) return;
    // 文字数やボタンの部品が動き始めてから戻す
    this.timer = setTimeout(() => this.restore(draft), 0);
  }

  disconnect() {
    clearTimeout(this.timer);
  }

  save() {
    saveDraft({
      owner: this.ownerValue,
      form: this.form,
      fields: Object.fromEntries(this.fieldTargets.map((field) => [field.name, field.value])),
      image: this.imageTarget.querySelector('input[type="file"]').files.length > 0,
    });
  }

  restore(draft) {
    this.fieldTargets.forEach((field) => {
      const value = draft.fields[field.name];
      if (value === undefined) return;
      if (field.type === 'select-one' && ![...field.options].some((option) => option.value === value)) return;
      field.value = value;
      field.dispatchEvent(new Event('input', { bubbles: true }));
      field.dispatchEvent(new Event('change', { bubbles: true }));
    });
    this.restoredTarget.classList.remove('hidden');
    this.imageLostTarget.classList.toggle('hidden', !draft.image);
  }

  // どの記録の画面か（新しい投稿は "new"、編集は記録の番号）
  get form() {
    return this.element.dataset.draftForm;
  }
}
