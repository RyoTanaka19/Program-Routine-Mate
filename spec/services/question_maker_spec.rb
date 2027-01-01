require 'rails_helper'

RSpec.describe QuestionMaker do
  let(:user) { create(:user, name: "花子") }
  let(:study_log) { create(:study_log, user: user, study_genre: create(:study_genre, user: user, name: "Ruby"), content: "配列", text: "pushで足せる") }
  let(:made) do
    { question: "配列の最後に足すメソッドは？", correct_choice: "push", wrong_choice_1: "pop", wrong_choice_2: "shift", wrong_choice_3: "first", explanation: "pushは最後に足します。" }
  end
  let(:messages) { double }

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with("ANTHROPIC_API_KEY").and_return("test-key")
    allow(Anthropic::Client).to receive(:new).and_return(double(messages: messages))
  end

  def reply(text, stop_reason: :end_turn)
    allow(messages).to receive(:create).and_return(double(stop_reason: stop_reason, content: [ double(type: :thinking), double(type: :text, text: text) ]))
  end

  it "問題・選択肢・正解・解説をそろえて返し、正解の場所はかたよらない" do
    reply(made.to_json)
    letters = Array.new(60) do
      challenge = StudyChallenge.new(described_class.call(study_log))
      expect(challenge.question_body).to eq("配列の最後に足すメソッドは？")
      expect(challenge.choices.values).to match_array(%w[push pop shift first])
      expect(challenge.choices[challenge.correct_answer]).to eq("push")
      expect(challenge.answer_explanation).to eq("正解は「#{challenge.correct_answer}. push」です。\n\npushは最後に足します。")
      challenge.correct_answer
    end
    expect(letters.uniq).to match_array(%w[A B C D])
  end

  it "学習の記録・日数・前に出した問題を渡し、名前やメールアドレスは渡さない" do
    create(:study_challenge, study_log: study_log, user_response: "前の問題文\n\nA. 1\nB. 2\nC. 3\nD. 4\n正解: A")
    reply(made.to_json)
    described_class.call(study_log)
    expect(messages).to have_received(:create) do |request|
      sent = request[:messages].sole[:content]
      expect(request[:model]).to eq("claude-sonnet-5-6")
      expect(sent).to include("ジャンル: Ruby", "学習日数: 1日", "学習内容: 配列", "学んだこと: pushで足せる", "前の問題文")
      expect(sent).not_to include("花子")
      expect(sent).not_to include(user.email)
    end
  end

  it "使えない答えやエラーのときは nil を返す" do
    reply(made.to_json, stop_reason: :max_tokens)
    expect(described_class.call(study_log)).to be_nil
    reply('{"question": "途中で')
    expect(described_class.call(study_log)).to be_nil
    reply(made.merge(explanation: " ").to_json)
    expect(described_class.call(study_log)).to be_nil
    reply(made.merge(wrong_choice_1: "push ").to_json)
    expect(described_class.call(study_log)).to be_nil
    allow(messages).to receive(:create).and_raise(Anthropic::Errors::APIConnectionError.new(url: URI("https://example.com")))
    expect(described_class.call(study_log)).to be_nil
  end

  it "問題文のコードに「A.」で始まる行があっても、選択肢と取りちがえない" do
    reply(made.merge(question: "次のコードは？\nA. これは問題文\nputs 1").to_json)
    challenge = StudyChallenge.new(described_class.call(study_log))
    expect(challenge.question_body).to eq("次のコードは？\nA. これは問題文\nputs 1")
    expect(challenge.choices.values).to match_array(%w[push pop shift first])
  end
end
