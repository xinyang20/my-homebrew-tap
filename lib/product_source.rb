# frozen_string_literal: true
require "json"
require "open3"

module ProductSource
  extend self

  # The public macOS builds use ad hoc signatures, without an Apple Team ID.
  APPS = {
    "tokendog" => ["TokenDog", "cn.xinyang20.TokenDog", :sonoma, "AI coding usage and quota monitor"],
    "uttervia" => ["Uttervia", "com.uttervia.desktop", :ventura, "Chinese and English voice input"]
  }.freeze

  def release(token)
    name = APPS.fetch(token).first
    # Actions fetches metadata in a separate step so the sync process has no token.
    if (directory = ENV["PRODUCT_RELEASE_DIR"])
      file = File.join(directory, "#{name}.json")
      return parse(token, JSON.parse(File.read(file))) if File.file?(file)
    end
    body, _, status = Open3.capture3("/usr/bin/curl", "-qfsS", "--proto", "=https", "--max-time", "20",
                                    "--retry", "2", "--retry-all-errors", "--max-filesize", "1048576",
                                    "https://api.github.com/repos/xinyang20/#{name}/releases/latest")
    raise "GitHub release request failed (curl #{status.exitstatus})" unless status.success?
    parse(token, JSON.parse(body))
  end

  def parse(token, data)
    name = APPS.fetch(token).first
    raise "Expected a published stable release" unless data["draft"] == false && data["prerelease"] == false
    tag = data.fetch("tag_name")
    raise "Invalid release tag" unless /\Av\d+\.\d+\.\d+\z/.match?(tag)
    assets = data.fetch("assets").select { |asset| asset["name"] == "#{name}.dmg" }
    raise "Expected exactly one macOS DMG" unless assets.one?
    asset = assets.first
    url = "https://github.com/xinyang20/#{name}/releases/download/#{tag}/#{name}.dmg"
    raise "Unexpected release URL" unless asset["browser_download_url"] == url
    raise "Incomplete release asset" unless asset["state"] == "uploaded" && asset.fetch("size").positive?
    digest = /\Asha256:([0-9a-f]{64})\z/.match(asset["digest"]) or raise "Missing GitHub asset digest"
    [tag.delete_prefix("v"), url, digest[1]]
  end
end
