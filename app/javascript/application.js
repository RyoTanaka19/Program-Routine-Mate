import { Turbo } from '@hotwired/turbo-rails';

import './controllers';

import './channels';

import { confirmDialog } from './custom/dialog';
import { clearUnusedDraft } from './custom/draft';

// 削除や退会の前の確認を、アプリのデザインで出す
Turbo.config.forms.confirm = confirmDialog;

document.addEventListener('turbo:load', clearUnusedDraft);
