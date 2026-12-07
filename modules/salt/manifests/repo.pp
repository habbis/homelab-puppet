# @summary Configures the Salt Project package repository (packages.broadcom.com).
#   Use via the main `salt` class (salt::manage_repo).
#
# Debian/Ubuntu : deb822 source + armored signing key, optional apt pin to a major version
# RedHat family : yumrepo, optionally limited to one major version with includepkgs
#
# @api private
class salt::repo {
  $version = $salt::repo_version

  case $facts['os']['family'] {
    'Debian': {
      $baseurl  = $salt::repo_baseurl ? {
        undef   => 'https://packages.broadcom.com/artifactory/saltproject-deb',
        default => $salt::repo_baseurl,
      }
      $keyring  = '/etc/apt/keyrings/salt-archive-keyring.asc'

      file { '/etc/apt/keyrings':
        ensure => directory,
        owner  => 'root',
        group  => 'root',
        mode   => '0755',
      }

      # Armored key: apt accepts it directly when the file ends in .asc
      file { $keyring:
        ensure => file,
        owner  => 'root',
        group  => 'root',
        mode   => '0644',
        source => $salt::repo_gpgkey,
        notify => Exec['salt-apt-update'],
      }

      file { '/etc/apt/sources.list.d/salt.sources':
        ensure  => file,
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => @("SOURCES"),
          # Managed by Puppet
          Types: deb
          URIs: ${baseurl}
          Suites: stable
          Components: main
          Signed-By: ${keyring}
          | SOURCES
        require => File[$keyring],
        notify  => Exec['salt-apt-update'],
      }

      $pin_ensure = $version ? {
        'latest' => absent,
        default  => file,
      }

      file { '/etc/apt/preferences.d/salt-pin-1001':
        ensure  => $pin_ensure,
        owner   => 'root',
        group   => 'root',
        mode    => '0644',
        content => "# Managed by Puppet\nPackage: salt-*\nPin: version ${version}.*\nPin-Priority: 1001\n",
        notify  => Exec['salt-apt-update'],
      }

      exec { 'salt-apt-update':
        command     => 'apt-get update',
        path        => ['/usr/bin', '/usr/sbin', '/bin', '/sbin'],
        refreshonly => true,
      }
    }

    'RedHat': {
      $baseurl = $salt::repo_baseurl ? {
        undef   => 'https://packages.broadcom.com/artifactory/saltproject-rpm/',
        default => $salt::repo_baseurl,
      }

      # The RPM repo holds every major version; includepkgs keeps only the chosen one.
      $includepkgs = $version ? {
        'latest' => absent,
        default  => "salt-${version}.* salt-*-${version}.*",
      }

      yumrepo { 'salt-repo':
        ensure      => present,
        descr       => "Salt Project repo (${version})",
        baseurl     => $baseurl,
        enabled     => '1',
        gpgcheck    => '1',
        gpgkey      => $salt::repo_gpgkey,
        priority    => '10',
        includepkgs => $includepkgs,
      }
    }

    default: {
      fail("salt::repo: unsupported OS family '${facts['os']['family']}' (Debian and RedHat only). Set salt::manage_repo to false.")
    }
  }
}

