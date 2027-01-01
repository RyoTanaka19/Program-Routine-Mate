require 'rails_helper'

RSpec.describe StudyLog, type: :model do
  let(:user) { create(:user) }
  let(:study_genre) { create(:study_genre, user: user) }

  describe 'バリデーション' do
    it '有効なファクトリを持つこと' do
      log = build(:study_log, user: user, study_genre: study_genre)
      expect(log).to be_valid
    end

    it 'contentがなければ無効' do
      log = build(:study_log, content: nil, user: user, study_genre: study_genre)
      log.validate
      expect(log.errors.full_messages).to include("学習内容を入力してください")
    end

    it 'textがなければ無効' do
      log = build(:study_log, text: nil, user: user, study_genre: study_genre)
      log.validate
      expect(log.errors.full_messages).to include("学習内容から学んだことを入力してください")
    end

    it 'dateがなければ無効' do
      log = build(:study_log, date: nil, user: user, study_genre: study_genre)
      log.validate
      expect(log.errors[:date]).to include("を入力してください")
    end
  end

  describe 'アソシエーション' do
    it 'userに属している' do
      assoc = described_class.reflect_on_association(:user)
      expect(assoc.macro).to eq :belongs_to
    end

    it 'study_genreに属している' do
      assoc = described_class.reflect_on_association(:study_genre)
      expect(assoc.macro).to eq :belongs_to
    end

    it 'study_likesを複数持つ' do
      assoc = described_class.reflect_on_association(:study_likes)
      expect(assoc.macro).to eq :has_many
    end

    it 'study_liked_usersを持つ' do
      assoc = described_class.reflect_on_association(:study_liked_users)
      expect(assoc.macro).to eq :has_many
    end

    it 'study_commentsを複数持つ' do
      assoc = described_class.reflect_on_association(:study_comments)
      expect(assoc.macro).to eq :has_many
    end
  end

  describe '#ai_prompt' do
    it 'ジャンルの名前・学習内容・学んだことをAIに渡す' do
      genre = create(:study_genre, user: user, name: "Ruby_on_Rails")
      log = build(:study_log, user: user, study_genre: genre, content: "配列", text: "mapを学んだ")
      expect(log.ai_prompt).to include("ジャンル: Ruby on Rails\n", "学習内容: 配列\n", "学んだこと: mapを学んだ\n")
    end
  end
end
