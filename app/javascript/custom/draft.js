// 送った内容を、このタブの中だけに残す（ログインが切れていたときに、書いた内容を戻すため）
const KEY = 'study-log-draft';

export function saveDraft(draft) {
  try {
    sessionStorage.setItem(KEY, JSON.stringify(draft));
  } catch {
    // 保存できないブラウザでも、投稿はできるようにする
  }
}

export function loadDraft() {
  try {
    return JSON.parse(sessionStorage.getItem(KEY));
  } catch {
    return null;
  }
}

export function clearDraft() {
  try {
    sessionStorage.removeItem(KEY);
  } catch {
    // 使えないブラウザでは、残っているものもない
  }
}

// ログインできていて、戻す画面でもなければ、もう使わない（次にこのタブを使う人に残さない）
export function clearUnusedDraft() {
  if (document.body.dataset.signedIn && !document.querySelector('[data-draft-restore-value="true"]')) clearDraft();
}
