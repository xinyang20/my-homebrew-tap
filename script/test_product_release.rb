# frozen_string_literal: true
require_relative "sync"

def fixture(name)
  {
    "tag_name" => "v1.2.10", "draft" => false, "prerelease" => false,
    "assets" => [
      { "name" => "latest.json" },
      { "name" => "#{name}.dmg", "state" => "uploaded", "size" => 123, "digest" => "sha256:#{"a" * 64}",
        "browser_download_url" => "https://github.com/xinyang20/#{name}/releases/download/v1.2.10/#{name}.dmg" }
    ]
  }
end

def reject_release
  data = fixture("TokenDog")
  yield data, data["assets"].last
  begin
    ProductSource.parse("tokendog", data)
  rescue RuntimeError
    return
  end
  raise "Accepted invalid release"
end

ProductSource::APPS.each do |token, (name, _, macos, _)|
  data = fixture(name)
  url = data["assets"].last["browser_download_url"]
  raise "Invalid release" unless ProductSource.parse(token, data) == ["1.2.10", url, "a" * 64]

  source = generate_product(token, "1.2.10", "a" * 64)
  cask = Cask::CaskLoader.from_content(source)
  raise "Incorrect product" unless cask.token == token && cask.homepage.to_s == "https://#{token}.xinyang20.cn/"
  raise "Incorrect URL" unless cask.url.to_s == url
  raise "Incorrect architecture" unless cask.depends_on.arch == [{ type: :arm, bits: 64 }]
  raise "Incorrect OS" unless cask.depends_on.macos.version == MacOSVersion.from_symbol(macos)

  file = File.join(ROOT, "Casks", "#{token}.rb")
  next unless File.file?(file)
  current = File.read(file)
  installed = Cask::CaskLoader.from_content(current)
  expected = generate_product(token, installed.version.to_s, installed.sha256.to_s)
  raise "Cask differs from template: #{token}" unless current == expected
end

reject_release { |data| data["draft"] = true }
reject_release { |data| data["prerelease"] = true }
reject_release { |data| data["tag_name"] = "v1.2.10-beta" }
reject_release { |data| data["assets"].pop }
reject_release { |data, asset| data["assets"] << asset }
reject_release { |_, asset| asset["state"] = "starter" }
reject_release { |_, asset| asset["size"] = 0 }
reject_release { |_, asset| asset.delete("digest") }
reject_release { |_, asset| asset["browser_download_url"].sub!("TokenDog", "Uttervia") }
reject_release { |_, asset| asset["browser_download_url"].sub!("github.com", "example.org") }
reject_release { |_, asset| asset["browser_download_url"].sub!("1.2.10", "1.2.9") }

Dir.mktmpdir do |dir|
  previous = ENV["PRODUCT_RELEASE_DIR"]
  begin
    ENV["PRODUCT_RELEASE_DIR"] = dir
    ProductSource::APPS.each do |token, (name, *)|
      data = fixture(name)
      File.write(File.join(dir, "#{name}.json"), JSON.generate(data))
      raise "Wrong release file" unless ProductSource.release(token) == ProductSource.parse(token, data)
    end
  ensure
    ENV["PRODUCT_RELEASE_DIR"] = previous
  end

  runner = Object.new
  def runner.releases(token) = [ProductSource.parse(token, fixture("TokenDog"))]
  def runner.package_digest(*) = raise("Unexpected download")
  def runner.warn(*) = nil
  def runner.puts(*) = nil
  file = File.join(dir, "tokendog.rb")
  runner.send(:sync, "tokendog", true, directory: dir)
  raise "Preview wrote a file" if File.exist?(file)
  %w[1.2.10 1.2.11].each do |version|
    current = generate_product("tokendog", version, "a" * 64)
    File.write(file, current)
    runner.send(:sync, "tokendog", false, directory: dir)
    raise "Replaced existing version" unless File.read(file) == current
  end
  File.write(file, generate_product("tokendog", "1.2.10", "b" * 64))
  begin
    runner.send(:sync, "tokendog", false, directory: dir)
    raise "Accepted changed release asset"
  rescue RuntimeError => e
    raise unless e.message == "Existing GitHub release asset changed"
  end
  File.write(file, generate_product("tokendog", "1.2.9", "b" * 64))
  def runner.package_digest(_token, _version, _url, expected) = expected
  runner.send(:sync, "tokendog", false, directory: dir)
  raise "Failed to upgrade" unless File.read(file) == generate_product("tokendog", "1.2.10", "a" * 64)
end
puts "Product release checks passed"
