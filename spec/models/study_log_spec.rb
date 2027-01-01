require 'rails_helper'

RSpec.describe StudyLog, type: :model do
  include ActiveSupport::Testing::TimeHelpers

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
      expect(log.errors[:content]).to include("学習内容を入力してください")
    end

    it 'textがなければ無効' do
      log = build(:study_log, text: nil, user: user, study_genre: study_genre)
      log.validate
      expect(log.errors[:text]).to include("学習内容から学んだことを入力してください")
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
      expect(log.ai_prompt).to eq("ジャンル: Ruby on Rails\n学習内容: 配列\n学んだこと: mapを学んだ")
    end
  end

  describe '#calculate_study_duration（コールバック）' do
    it 'study_reminderがない場合はtotal_study_timeがnilのまま' do
      log = build(:study_log, study_reminder: nil, user: user, study_genre: study_genre)
      log.save
      expect(log.total_study_time).to be_nil
    end

    it '現在時刻がリマインダー時間内ならtotal_study_timeが設定される' do
      start_time = Time.current + 1.minute
      end_time = Time.current + 10.minutes
      reminder = create(:study_reminder, user: user, start_time: start_time, end_time: end_time)

      travel_to(start_time + 1.minute) do
        log = create(:study_log, study_reminder: reminder, user: user, study_genre: study_genre)
        expect(log.total_study_time).to be >= 0
      end
    end

    it '現在時刻がリマインダー時間外ならtotal_study_timeはnilになる' do
      start_time = Time.current + 10.minutes
      end_time = Time.current + 20.minutes
      reminder = create(:study_reminder, user: user, start_time: start_time, end_time: end_time)

      travel_to(Time.current) do
        log = create(:study_log, study_reminder: reminder, user: user, study_genre: study_genre)
        expect(log.total_study_time).to be_nil
      end
    end
  end
end
