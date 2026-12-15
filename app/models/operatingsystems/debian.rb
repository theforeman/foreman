class Debian < Operatingsystem
  PXEFILES = {:kernel => "linux", :initrd => "initrd.gz"}

  def bootloader_universe_boot_files(architecture)
    return nil unless Operatingsystem::UNIVERSE_ARCHITECTURES.include?(architecture.name) && bootloader_universe_supported?

    directory = bootloader_universe_directory(architecture)
    { kernel: "#{directory}/linux", initrd: "#{directory}/initrd.gz" }
  end

  def bootloader_source_architecture(architecture)
    { 'x86_64' => 'amd64', 'aarch64' => 'arm64' }.fetch(architecture.name, architecture.name)
  end

  def bootloader_universe_archive_types
    return [] unless bootloader_universe_supported?

    guess_os == 'ubuntu' ? [:tgz, :iso] : [:tgz]
  end

  def bootloader_universe_requests(source_prefix:, architecture:)
    return [] unless Operatingsystem::UNIVERSE_ARCHITECTURES.include?(architecture.name) && bootloader_universe_supported?

    directory = bootloader_universe_directory(architecture)
    boot_files = bootloader_universe_boot_files(architecture)
    source_architecture = bootloader_source_architecture(architecture)
    efi_suffix = architecture.bootfilename_efi
    grub = "#{directory}/grub#{efi_suffix}.efi"

    if guess_os == 'ubuntu'
      ubuntu_bootloader_requests(source_prefix, directory, grub, boot_files, source_architecture, efi_suffix)
    else
      debian_bootloader_requests(source_prefix, directory, grub, boot_files, source_architecture, efi_suffix)
    end
  end

  def bootloader_universe_supported?
    return true unless guess_os == 'ubuntu'

    Gem::Version.new(release.to_s) >= Gem::Version.new('25.10')
  end

  def pxedir(medium_provider = nil)
    if is_subiquity? # support Ubuntu 22.04, which drops legacy_image support
      'casper'
    elsif (guess_os == 'ubuntu' && major.to_i >= 20) # support ubuntu focal(20), which moved pxe files to legacy_image
      'dists/$release/main/installer-$arch/current/legacy-images/netboot/' + guess_os + '-installer/$arch'
    else
      'dists/$release/main/installer-$arch/current/images/netboot/' + guess_os + '-installer/$arch'
    end
  end

  def preseed_server(medium_provider)
    medium_provider.medium_uri.select(:host, :port).compact.join(':')
  end

  def preseed_path(medium_provider)
    medium_provider.medium_uri(&method(:transform_vars)).select(:path, :query).compact.join('?')
  end

  def boot_file_sources(medium_provider, &block)
    super do |vars|
      vars = yield(vars) if block_given?

      transform_vars(vars)
    end
  end

  def available_loaders
    self.class.all_loaders
  end

  def pxe_type
    "preseed"
  end

  # Does this OS family use release_name in its naming scheme
  def use_release_name?
    true
  end

  # Helper text shown next to release name (do not use i18n)
  def release_name_help
    'bullseye, focal, buster, bionic, stretch, xenial...'
  end

  def display_family
    "Debian"
  end

  def shorten_description(description)
    return "" if description.blank?
    s = description.dup
    s.gsub!('GNU/Linux', '')
    s.gsub!(/\(.+?\)/, '')
    s.squeeze! " "
    s.strip!
    s += '.' + minor unless minor.blank? || s.include?('.')
    s.presence || description
  end

  def pxe_file_names(medium_provider)
    if is_subiquity?
      {
        kernel: 'vmlinuz',
        initrd: 'initrd',
      }
    else
      super
    end
  end

  private

  def debian_bootloader_requests(source_prefix, directory, grub, boot_files, source_architecture, efi_suffix)
    shim = "#{directory}/shim#{efi_suffix}.efi"
    archive = "dists/#{release_name}/main/installer-#{source_architecture}/current/images/netboot/netboot.tar.gz"
    [{
      extract: {
        source: bootloader_source_url(source_prefix, archive),
        destination: "#{directory}/netboot.tar.gz",
        type: 'tgz',
        files: {
          boot_files[:kernel] => "debian-installer/#{source_architecture}/linux",
          boot_files[:initrd] => "debian-installer/#{source_architecture}/initrd.gz",
          grub => "debian-installer/#{source_architecture}/grub#{efi_suffix}.efi",
          shim => "debian-installer/#{source_architecture}/bootnet#{efi_suffix}.efi",
        },
        symlinks: {
          "#{directory}/boot.efi" => grub,
          "#{directory}/boot-sb.efi" => shim,
        },
      },
    }]
  end

  def ubuntu_bootloader_requests(source_prefix, directory, grub, boot_files, source_architecture, efi_suffix)
    shim = "#{directory}/shim#{efi_suffix}.efi"
    [{
      extract: {
        # Ubuntu netboot tarballs are available starting with 25.10.
        source: bootloader_source_url(source_prefix, "#{release}/ubuntu-#{release}-netboot-#{source_architecture}.tar.gz"),
        destination: "#{directory}/netboot.tar.gz",
        type: 'tgz',
        files: {
          boot_files[:kernel] => "#{source_architecture}/linux",
          boot_files[:initrd] => "#{source_architecture}/initrd",
          grub => "#{source_architecture}/grub#{efi_suffix}.efi",
          shim => "#{source_architecture}/boot#{efi_suffix}.efi",
        },
        symlinks: {
          "#{directory}/boot.efi" => grub,
          "#{directory}/boot-sb.efi" => shim,
        },
      },
    }, {
      source: bootloader_source_url(source_prefix, "#{release}/ubuntu-#{release}-live-server-#{source_architecture}.iso"),
      destination: "#{directory}/boot.iso",
    }]
  end

  # tries to guess if this an ubuntu or a debian os
  def guess_os
    (name =~ /ubuntu/i) ? "ubuntu" : "debian"
  end

  def is_subiquity?
    return false if guess_os != "ubuntu"
    return false if major.to_i < 20
    return false if major.to_i == 20 && minor.present? && minor.to_i <= 2
    true # Ubuntu release 20.04.3 or newer
  end

  def transform_vars(vars)
    vars[:arch] = vars[:arch].sub('x86_64', 'amd64')
    vars[:arch] = vars[:arch].sub('aarch64', 'arm64')
  end
end
