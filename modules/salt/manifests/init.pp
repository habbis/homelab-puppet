# @summary Installs a Salt minion, and optionally a Salt master on the same node.
#
# role => 'minion' : salt-minion only
# role => 'master' : salt-master + salt-minion (the local minion points at 127.0.0.1)
#
# @example Minion only
#   class { 'salt':
#     master => 'salt.example.com',
#   }
#
# @example Master + minion
#   class { 'salt':
#     role => 'master',
#   }
#
# @param role                 'minion' or 'master' (master also installs a minion).
# @param master               Master address for the minion. Default: 127.0.0.1 on a master, 'salt' otherwise.
# @param minion_id            Minion ID. Default: the node's FQDN.
# @param package_ensure       Ensure value for the Salt packages.
# @param service_ensure       Ensure value for the Salt services.
# @param service_enable       Start the Salt services at boot.
# @param minion_config        Extra minion settings, merged over the defaults.
# @param manage_repo          Configure the Salt Project repo (Debian and RedHat families).
# @param repo_version         Major version to stay on (e.g. '3008', '3006'), or 'latest'.
# @param repo_baseurl         Repo URL override, e.g. an internal mirror. Default: packages.broadcom.com.
# @param repo_gpgkey          URL of the repo signing key.
# @param file_roots           Master file_roots (directories are created).
# @param pillar_roots         Master pillar_roots (directories are created).
# @param interface            Interface the master listens on.
# @param auto_accept          Master accepts all minion keys automatically.
# @param accept_local_minion  On a master, accept the local minion's key (when auto_accept is false).
# @param master_config        Extra master settings, merged over the defaults.
class salt (
  Enum['minion', 'master']     $role                = 'minion',
  Optional[String[1]]          $master              = undef,
  String[1]                    $minion_id           = $facts['networking']['fqdn'],
  String[1]                    $package_ensure      = 'installed',
  Enum['running', 'stopped']   $service_ensure      = 'running',
  Boolean                      $service_enable      = true,
  Hash                         $minion_config       = {},
  # Package repository
  Boolean                      $manage_repo         = true,
  Variant[Enum['latest'], Pattern[/\A\d{4}\z/]] $repo_version = '3008',
  Optional[String[1]]          $repo_baseurl        = undef,
  String[1]                    $repo_gpgkey         = 'https://packages.broadcom.com/artifactory/api/security/keypair/SaltProjectKey/public',
  # Master-only settings
  Hash[String, Array[String]]  $file_roots          = { 'base' => ['/srv/salt'] },
  Hash[String, Array[String]]  $pillar_roots        = { 'base' => ['/srv/pillar'] },
  String[1]                    $interface           = '0.0.0.0',
  Boolean                      $auto_accept         = false,
  Boolean                      $accept_local_minion = true,
  Hash                         $master_config       = {},
) {
  $is_master = $role == 'master'

  if $master {
    $master_address = $master
  } elsif $is_master {
    $master_address = '127.0.0.1'
  } else {
    $master_address = 'salt'
  }

  if $manage_repo {
    contain salt::repo
    Class['salt::repo'] -> Class['salt::minion']
    if $is_master {
      Class['salt::repo'] -> Class['salt::master']
    }
  }

  if $is_master {
    contain salt::master
    Class['salt::master'] -> Class['salt::minion']
  }

  contain salt::minion

  # On a master node, accept the local minion's key once it shows up.
  if $is_master and $accept_local_minion and !$auto_accept {
    exec { "salt-accept-${minion_id}":
      command   => "salt-key -l unaccepted | grep -qx '${minion_id}' && salt-key -y -a '${minion_id}'",
      unless    => "salt-key -l accepted | grep -qx '${minion_id}'",
      path      => ['/usr/local/bin', '/usr/bin', '/usr/sbin', '/bin', '/sbin'],
      provider  => shell,
      tries     => 6,
      try_sleep => 10,
      require   => Class['salt::minion'],
    }
  }
}
