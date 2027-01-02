class StudyChallenge < ApplicationRecord
  has_many :study_answers, dependent: :destroy
  belongs_to :study_log

  scope :reviews, -> { where(review: true) }
  scope :unanswered, -> { where.missing(:study_answers) }

  CHOICE_LINES = /(?:^[A-D][.．:：]\s*.*(?:\n+|\z)){4}\z/

  # 正解を除いた、問題文と選択肢
  def question_text
    user_response.to_s.lines.reject { |line| line.match?(/^正解:/i) }.join.strip
  end

  # 選択肢も除いた、問題文だけ
  def question_body
    question_text.sub(CHOICE_LINES, "").strip
  end

  # 問題文を、文章（:text）とコード（:code）に分ける
  def question_blocks
    question_body.split(/\n\s*\n/).flat_map do |paragraph|
      lines = paragraph.lines
      sentences = lines.take_while { |line| line.match?(/[。？?]\s*\z/) }
      rest = lines.drop(sentences.size).join.chomp
      [ [ :text, sentences.join.strip ], [ rest.match?(/[<>{}();=]/) ? :code : :text, rest ] ].reject { |_, text| text.blank? }
    end
  end

  # 一覧に出す、コードを除いた問題文
  def question_summary
    question_blocks.filter_map { |kind, text| text if kind == :text }.join(" ").squish.presence || question_body.squish
  end

  # { "A" => "選択肢の文", … }
  def choices
    lines = question_text[CHOICE_LINES].to_s.scan(/^([A-D])[.．:：]\s*(.*)$/).to_h
    StudyAnswer::CHOICES.index_with { |letter| lines[letter].to_s }
  end

  def correct_answer
    user_response.to_s[/^正解:\s*([A-D])/, 1]
  end

  # 正解と解説。解説を一緒に残す前に作った問題では、正解だけを伝える
  def answer_explanation
    answer = [ "#{correct_answer}.", choices[correct_answer] ].compact_blank.join(" ")
    [ "正解は「#{answer}」です。", explanation ].compact_blank.join("\n\n")
  end
end
