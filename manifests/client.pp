# slurm::client includes everything needed for client hosts
class slurm::client (
  Array   $slurm_client_pkgs     = ['slurm-slurmd','slurm-pam_slurm'],
  String  $slurmd_service_name   = 'slurmd',
  String  $service_ensure        = 'running',
  Boolean $service_enable        = true,
  String  $sackd_service_name    = 'sackd',
  String  $sackd_service_ensure  = 'running',
  Boolean $sackd_service_enable  = true,
  String  $constrain_cores       = 'yes',
  String  $constrain_ram_space   = 'yes',
  String  $constrain_swap_space  = 'yes',
  String  $constrain_devices     = 'yes',
  String  $container_scratch     = '/tmp',
  Boolean $check_kernel          = false,
  String  $kernel_version        = '4.18.0-425.10.1.el8_7.x86_64',
  String  $orphan_check          = 'present',
) {
  include slurm::common

  $slurm_version = $slurm::common::slurm_version
  $slurm_user    = $slurm::common::slurm_user
  $slurm_group   = $slurm::common::slurm_group
  $conf_server   = $slurm::common::conf_server

  ensure_packages($slurm_client_pkgs, {
      'ensure' => $slurm_version,
      'require' => [
        File['/var/slurmd/run'],
        File['/var/slurmd/spool/slurmd'],
        Mount['/slurm/etc'],
      ]
    },
  )

  file { '/etc/slurm/slurm.conf':
    ensure => 'absent',
    target => '/slurm/etc/slurm/slurm.conf',
  }

  file { '/etc/slurm/topology.conf':
    ensure => 'absent',
    target => '/slurm/etc/slurm/topology.conf',
  }

  file { '/var/slurmd':
    ensure  => directory,
    owner   => $slurm_user,
    group   => $slurm_group,
    backup  => false,
    require => [
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }

  file { '/var/slurmd/run':
    ensure => directory,
    owner  => $slurm_user,
    group  => $slurm_group,
    backup => false,
    require => [
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }

  file { '/var/slurmd/spool':
    ensure => directory,
    owner  => $slurm_user,
    group  => $slurm_group,
    backup => false,
    require => [
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }

  file { '/var/slurmd/spool/slurmd':
    ensure => directory,
    owner  => $slurm_user,
    group  => $slurm_group,
    backup => false,
    require => [
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }

  file { '/usr/local/bin/slurm_task_prolog':
    content => template('slurm/slurm_task_prolog.erb'),
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }

  if $service_enable {
    $service_name=$slurmd_service_name
  } else {
    $service_name=$sackd_service_name
  }
  
  file { '/usr/local/sbin/slurm_restart':
    content => template('slurm/slurm_restart.erb'),
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }

  file { '/usr/local/bin/node_monitor':
    content => template('slurm/node_monitor.erb'),
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
    require => [
      Class['profile::nhc'],
    ],
  }

  file { '/usr/local/bin/watch':
    source  => 'puppet:///modules/slurm/watch',
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }

  file { '/usr/local/sbin/orphan_check.sh':
    source  => 'puppet:///modules/slurm/orphan_check.sh',
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }

  cron { 'orphan_check':
    ensure  => $orphan_check,
    command => '/usr/local/sbin/orphan_check.sh',
    user    => 'root',
    minute  => fqdn_rand(60),
    require => File['/usr/local/sbin/orphan_check.sh'],
  }

  file { '/etc/slurm/prolog.d':
    ensure => directory,
    owner  => 'root',
    group  => 'root',
  }

  file { '/etc/slurm/epilog.d':
    ensure => directory,
    owner  => 'root',
    group  => 'root',
  }

  file { '/etc/slurm/prolog.d/dummy.sh':
    source  => 'puppet:///modules/slurm/prolog.d/dummy.sh',
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
    require => File['/etc/slurm/prolog.d'],
  }

  file { '/etc/slurm/epilog.d/dummy.sh':
    source  => 'puppet:///modules/slurm/epilog.d/dummy.sh',
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
    require => File['/etc/slurm/epilog.d'],
  }

  file { '/etc/slurm/acct_gather.conf' :
    content => template('slurm/acct_gather.conf.erb'),
    owner   => 'root',
    group   => 'root',
    require => [
      Package['slurm'],
      File['/etc/slurm'],
    ],
  }

  file { '/etc/slurm/cgroup.conf' :
    content => template('slurm/cgroup.conf.erb'),
    owner   => 'root',
    group   => 'root',
    require => [
      Package['slurm'],
      File['/etc/slurm'],
    ],
  }

  systemd::dropin_file { '10-slurmd-configless.conf':
    unit    => 'slurmd.service',
    content => template('slurm/slurmd-configless.conf.erb'),
  }

  service { 'slurmd':
    ensure  => $service_ensure,
    name    => $slurmd_service_name,
    enable  => $service_enable,
    require => [
      Package['slurm-slurmd'],
      Service['munge'],
      File['/var/slurmd/run'],
      File['/var/slurmd/spool/slurmd'],
      File['/etc/slurm/prolog.d'],
      File['/etc/slurm/epilog.d'],
      File['/usr/local/bin/slurm_task_prolog'],
      File['/usr/local/bin/node_monitor'],
      Systemd::Dropin_file['10-slurmd-configless.conf'],
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }
  
  if !$service_enable {
    ensure_packages('slurm-sackd', {'ensure' => $slurm_version})

    systemd::dropin_file { '10-sackd-slurm-user.conf':
      unit    => 'sackd.service',
      content => template('slurm/slurm-user-dropin.erb'),
    }
  
    systemd::dropin_file { '10-sackd-configless.conf':
      unit    => 'sackd.service',
      content => template('slurm/sackd-configless.conf.erb'),
    }
  
    service { 'sackd':
      ensure  => $sackd_service_ensure,
      name    => $sackd_service_name,
      enable  => $sackd_service_enable,
      require => [
        Package['slurm-sackd'],
        Service['munge'],
        Systemd::Dropin_file['10-sackd-configless.conf'],
        User[$slurm_user],
        Group[$slurm_group],
      ],
    }
  } 
}
