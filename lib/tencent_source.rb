# frozen_string_literal: true
require "json"
require "open3"
require "uri"

module TencentSource
  extend self
  QQ_CONFIGS = [
    "https://qq-web.cdn-go.cn/im.qq.com_new/latest/rainbow/pcConfig.json",
    "https://im.qq.com/proxy/domain/qq-web.cdn-go.cn/im.qq.com_new/latest/rainbow/pcConfig.json"
  ].freeze
  QQ_API = "https://im.qq.com/http2rpc/gotrpc/noauth/trpc.qqntv2.urlsign.UrlSign/GetSign"
  QQ_PATH = %r{\Ahttps://qqdl\.gtimg\.cn/qqfile/QQNT(?:V2)?/[0-9.]+/release/[a-f0-9]+/QQ_(\d+\.\d+\.\d+_\d{6,8}_\d+)\.dmg\z}
  DOCS_API = "https://docs.qq.com/api/package/get?channel_id=30001&version_id=latest&package_name=TencentDocs-"
  DOCS_PATH = %r{\Ahttps://desktop(?:-gz)?\.docs\.qq\.com/Installer/30001/(\d+\.\d+\.\d+)/TencentDocs-(arm64|x64)\.dmg\z}

  def request(*args)
    out, _, status = Open3.capture3("/usr/bin/curl", "-qfsS", "--proto", "=https", "--max-time", "30",
                                    "--retry", "2", "--max-filesize", "4194304", *args)
    raise "Tencent metadata request failed (curl #{status.exitstatus})" unless status.success?
    out
  end

  def version_key(version)
    version.scan(/\d+/).map(&:to_i)
  end

  def qq_release
    # A successful CDN response can still contain an older release.
    candidates = QQ_CONFIGS.filter_map do |endpoint|
      host = URI(endpoint).host
      body = request("-H", "Cache-Control: no-cache", "#{endpoint}?ts=#{Time.now.to_i}")
      config = JSON.parse(body)
      mac = config["macOS"] if config.is_a?(Hash)
      raise "Missing QQ download URL" unless mac.is_a?(Hash) && mac["downloadUrl"].is_a?(String)
      url = mac["downloadUrl"].split("?", 2).first
      match = QQ_PATH.match(url) or raise "Unrecognized QQ release"
      puts "QQ #{host}: #{match[1]}"
      [match[1], url]
    rescue RuntimeError, JSON::ParserError => e
      warn "::warning::Ignoring QQ configuration from #{host} (#{e.class})"
      nil
    end
    raise "No valid QQ release" if candidates.empty?
    candidates.max_by { |version, _| version_key(version) }
  end

  def docs_release(arch)
    raise "Invalid architecture" unless %w[arm64 x64].include?(arch)
    link = request("-o", "/dev/null", "-w", "%{redirect_url}", "#{DOCS_API}#{arch}.dmg")
    url, signature = link.split("?", 2)
    match = DOCS_PATH.match(url) or raise "Unrecognized Tencent Docs release"
    raise "Missing signature or incorrect architecture" unless match[2] == arch && !signature.to_s.empty?
    [match[1], url, link]
  end

  def temporary_url(url)
    if QQ_PATH.match?(url)
      body = request("-H", "Content-Type: application/json", "-H", "Origin: https://im.qq.com",
                     "-H", "Referer: https://im.qq.com/", "-H", 'x-oidb: {"uint32_command":"0x9b8e","uint32_service_type":1}',
                     "--data", JSON.generate(url: url), QQ_API)
      link = JSON.parse(body).dig("data", "url")
      raise "Invalid QQ download response" unless link.is_a?(String) && link.start_with?("#{url}?") && URI(link).query.to_s != ""
      link
    elsif (match = DOCS_PATH.match(url))
      latest, _, link = docs_release(match[2])
      raise "Tencent Docs version changed. Refresh the tap and retry." unless latest == match[1]
      link
    else
      raise "Unsupported Tencent download URL"
    end
  rescue JSON::ParserError, URI::InvalidURIError
    raise "Invalid Tencent metadata"
  end
end
