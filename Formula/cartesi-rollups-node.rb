class CartesiRollupsNode < Formula
  desc "Reference implementation of the Cartesi Rollups Node"
  homepage "https://github.com/cartesi/rollups-node"
  url "https://github.com/cartesi/rollups-node/archive/refs/tags/v2.0.0-beta.1.tar.gz"
  sha256 "d3810dc8c5c8eab512f5172f7b283b332357517326f259743a794027766d4166"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+(?:-(?:alpha|beta)\.\d+)?)$/i)
  end

  bottle do
    root_url "https://ghcr.io/v2/cartesi/tap"
    manifest_sha256 "8e2c0a8a2d696f9fd0c8467714d3da2103c06b66a3fe0909fdd70d51a61ed001"
    sha256 cellar: :any, arm64_tahoe:   "02569bbeebcd35a8e57d03d62557665be851e4ea65f0fd5409a2603b227c8c6b"
    sha256 cellar: :any, arm64_sequoia: "f8b145e1bc63062d2c09f52dd0ed0a11d984165c70f8ee1937c911b68d58153a"
  end

  depends_on "go" => :build
  # 2.0.0-beta.1 targets the emulator 0.23 (its Dockerfile pins
  # EMULATOR_VERSION 0.23.0 and it requires MARCHID 23).
  depends_on "cartesi-machine-emulator"

  def install
    emulator = Formula["cartesi-machine-emulator"]

    # Point cgo at the emulator's opt prefix and bake an rpath there, as
    # upstream's Makefile does with its PREFIX, so the binaries find
    # libcartesi at runtime.
    ENV["CGO_CFLAGS"] = "-I#{emulator.opt_include}"
    ENV["CGO_LDFLAGS"] = "-L#{emulator.opt_lib}"
    ldflags = %W[
      -s -w
      -X github.com/cartesi/rollups-node/internal/version.BuildVersion=#{version}
      -r #{emulator.opt_lib}
    ]

    # These link against libcartesi and spawn `cartesi-jsonrpc-machine`. Build
    # them into bin, then let env_script_all_files move everything currently in
    # bin to libexec/bin and leave wrappers in bin that prepend the emulator's
    # bin, so the server is found even when the Homebrew prefix is not on PATH.
    machine_binaries = %w[node advancer machine-tool]
    machine_binaries.each do |name|
      system "go", "build", *std_go_args(ldflags:, output: bin/"cartesi-rollups-#{name}"),
             "./cmd/cartesi-rollups-#{name}"
    end
    bin.env_script_all_files(libexec/"bin", PATH: "#{emulator.opt_bin}:$PATH")

    # The remaining services and tools are pure Go. Build them with cgo off,
    # as upstream does, so a C dependency leaking into one fails the build.
    ENV["CGO_ENABLED"] = "0"
    other_binaries = %w[cli evm-reader validator claimer jsonrpc-api prt]
    other_binaries.each do |name|
      system "go", "build", *std_go_args(ldflags:, output: bin/"cartesi-rollups-#{name}"),
             "./cmd/cartesi-rollups-#{name}"
    end
  end

  test do
    assert_match "cartesi-rollups-cli version #{version}", shell_output("#{bin}/cartesi-rollups-cli --version")
    # Exercises the wrapper and dynamic linking against the emulator.
    assert_match "cartesi-rollups-node version #{version}", shell_output("#{bin}/cartesi-rollups-node --version")
    assert_match "cartesi-rollups-advancer version #{version}",
                 shell_output("#{bin}/cartesi-rollups-advancer --version")
  end
end
