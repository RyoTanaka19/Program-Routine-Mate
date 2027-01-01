// 選んだ画像を、保存する前に見せる
// （あとから画面に出てくる入力欄でも動くように、画面全体で待ち受ける）
const previews = {
  'study_log[image]': 'study_log_preview',
};

document.addEventListener('change', ({ target }) => {
  if (target.type !== 'file') return;

  const preview = document.getElementById(previews[target.name]);
  const file = target.files[0];
  if (!preview || !file) return;

  const reader = new FileReader();
  reader.onloadend = () => {
    preview.src = reader.result;
  };
  reader.readAsDataURL(file);
});
