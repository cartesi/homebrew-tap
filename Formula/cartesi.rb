require "language/node"

class Cartesi < Formula
  desc "CLI for developing Cartesi applications"
  homepage "https://github.com/cartesi/cli"
  url "https://registry.npmjs.org/@cartesi/cli/-/cli-2.0.0-beta.1.tgz"
  sha256 "535276c48bc660aed926cad547c97a88686f07797596c1a4a4bd041229fbd802"
  license "Apache-2.0"

  livecheck do
    url "https://registry.npmjs.org/@cartesi/cli"
    strategy :json do |json|
      json.dig("dist-tags", "beta")
    end
  end

  bottle do
    root_url "https://ghcr.io/v2/cartesi/tap"
    manifest_sha256 "d04ee080b1e403c964955e744ddae6cf9b18754c2ad279f4bca048787716b5bd"
    sha256 cellar: :any_skip_relocation, all: "46d487ccc8e41ba759c3fddc53a958bd702a16cd5f0e8c720ba6a3aa880c63df"
  end

  # 2.0.0-beta.1 requires cartesi-machine ^0.23.0 and runs whichever
  # `cartesi-machine` is first on PATH, so depend on the 0.23 emulator and
  # put it first on PATH below.
  depends_on "cartesi-machine-emulator"
  depends_on "cartesi-machine-linux-image"
  depends_on "cartesi-machine-rootfs-image"
  depends_on "cartesi-rollups-node"
  depends_on "cartesi-sling-node"
  depends_on "node"
  depends_on "xgenext2fs"

  def install
    system "npm", "install", *std_npm_args
    libexec.glob("bin/*").each do |f|
      (bin/f.basename).write_env_script f, PATH: "#{formula_opt_bin("cartesi-machine-emulator")}:$PATH"
    end

    # use node installed by the "node" formula instead of the PATH one
    inreplace libexec/"lib/node_modules/@cartesi/cli/dist/index.js", "#!/usr/bin/env node",
      "#!#{formula_opt_bin("node")}/node"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/cartesi --version")
    # The wrapper must put the 0.23 emulator ahead of any other cartesi-machine.
    assert_match formula_opt_bin("cartesi-machine-emulator").to_s, (bin/"cartesi").read
  end
end
