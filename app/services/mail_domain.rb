require "resolv"

# メールアドレスの「@の後ろ」が、メールを受け取れる宛先かを調べる
class MailDomain
  TIMEOUTS = [ 1, 1 ].freeze # 秒
  KNOWN_DOMAIN = "gmail.com".freeze

  def self.accepts_mail?(domain)
    Resolv::DNS.open do |dns|
      dns.timeouts = TIMEOUTS
      # 見つからないときは、調べる仕組み自体が止まっていないかを、必ずある宛先で確かめる
      found?(dns, domain) || !found?(dns, KNOWN_DOMAIN)
    end
  rescue StandardError => e
    Rails.logger.warn("[MailDomain] 宛先を調べられませんでした: #{e.class}")
    true
  end

  def self.found?(dns, domain)
    servers = dns.getresources(domain, Resolv::DNS::Resource::IN::MX)
    # 「メールを受け取らない」と決めている宛先は、行き先が空になっている
    return servers.any? { |server| server.exchange.to_s.present? } if servers.any?

    dns.getresources(domain, Resolv::DNS::Resource::IN::A).any? ||
      dns.getresources(domain, Resolv::DNS::Resource::IN::AAAA).any?
  end
  private_class_method :found?
end
