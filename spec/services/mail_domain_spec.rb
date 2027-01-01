require 'rails_helper'

RSpec.describe MailDomain do
  let(:dns) { instance_double(Resolv::DNS, :timeouts= => nil) }
  let(:records) { {} } # { [宛先, 種類（15はメール、1は住所）] => 見つかったもの }

  before do
    allow(described_class).to receive(:accepts_mail?).and_call_original
    allow(Resolv::DNS).to receive(:open).and_yield(dns)
    allow(dns).to receive(:getresources) { |domain, type| records.fetch([ domain, type::TypeValue ], []) }
    records[[ "gmail.com", 15 ]] = [ mail_server("mx.example") ]
  end

  def mail_server(name)
    Resolv::DNS::Resource::IN::MX.new(10, Resolv::DNS::Name.create("#{name}."))
  end

  it "メールを受け取る設定か、サーバーの住所があれば受け取れる" do
    records[[ "a.example", 15 ]] = [ mail_server("mx.a.example") ]
    records[[ "b.example", 1 ]] = [ :address ]
    expect(described_class.accepts_mail?("a.example")).to be true
    expect(described_class.accepts_mail?("b.example")).to be true
  end

  it "宛先がないか、「受け取らない」と決めていれば受け取れない" do
    records[[ "null.example", 15 ]] = [ mail_server("") ]
    records[[ "null.example", 1 ]] = [ :address ]
    expect(described_class.accepts_mail?("none.example")).to be false
    expect(described_class.accepts_mail?("null.example")).to be false
  end

  it "調べられないときは、正しい人を断らないように通す" do
    records.clear
    expect(described_class.accepts_mail?("none.example")).to be true
    allow(Resolv::DNS).to receive(:open).and_raise(Errno::ECONNREFUSED)
    expect(described_class.accepts_mail?("none.example")).to be true
  end
end
