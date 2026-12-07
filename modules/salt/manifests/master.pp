# @summary Installs and configures salt-master. Use via the main `salt` class.
#
# @api private
class salt::master {
  $config = {
    'interface'    => $salt::interface,
    'auto_accept'  => $salt::auto_accept,
    'file_roots'   => $salt::file_roots,
    'pillar_roots' => $salt::pillar_roots,
  } + $salt::master_config

  package { 'salt-master':
    ensure => $salt::package_ensure,
  }

  file { '/etc/salt/master.d':
    ensure  => directory,
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
    require => Package['salt-master'],
  }

  file { '/etc/salt/master.d/puppet.conf':
    ensure  => file,
    owner   => 'root',
    group   => 'root',
    mode    => '0640',
    content => "# Managed by Puppet\n${to_json($config)}\n",
    notify  => Service['salt-master'],
  }

  # Create the state and pillar directories.
  $root_dirs = unique(flatten(values($salt::file_roots) + values($salt::pillar_roots)))

  file { $root_dirs:
    ensure => directory,
    owner  => 'root',
    group  => 'root',
    mode   => '0755',
    before => Service['salt-master'],
  }

  service { 'salt-master':
    ensure => $salt::service_ensure,
    enable => $salt::service_enable,
  }
}
