# Class: slurm::master contains everything a slurm master will require
#
class slurm::master (
  Array             $slurm_master_pkgs       = ['slurm-slurmctld','slurm-slurmdbd'],
  String            $service_name            = 'slurmctld',
  String            $slurmdbd_purge_time     = '6month',
  String            $slurmdbd_pass           = '',
  String            $slurmdbd_loc            = '',
  String            $slurmdbd_debug_flags    = 'DB_USAGE',
  String            $slurmdbd_max_query_time = '30-00:00:00',
  String            $slurmdbd_auth_type      = 'auth/munge',
  Integer           $aio_max_nr              = 1048576,
  Integer           $somaxconn               = 4096,
  Integer           $syn_backlog             = 16384,
  Integer           $core_rmem_max           = 8388608,
  Integer           $core_wmem_max           = 8388608,
  String            $ipv4_tcp_rmem           = '4096 87380 8388608',
  String            $ipv4_tcp_wmem           = '4096 65536 8388608',
  Integer           $netdev_max_backlog      = 250000,
  Integer           $tcp_no_metrics_save     = 1,
  Integer           $tcp_moderate_rcvbuf     = 1,
  Integer           $max_open_files          = 8192,
  String            $max_stack_size          = 'infinity',
  Boolean           $enable_slurmrestd       = false,
  Boolean           $xdmod_cron              = false,
  String            $constrain_cores         = 'yes',
  String            $constrain_ram_space     = 'yes',
  String            $constrain_swap_space    = 'yes',
  String            $constrain_devices       = 'yes',
  Optional[String]  $jwt_key                 = 'file:///root/jwt_hs256.key',
){
  include slurm::common
  include slurm::repo

  $slurm_version = $slurm::common::slurm_version
  $cluster       = $slurm::common::cluster
  $slurm_user    = $slurm::common::slurm_user
  $slurm_group   = $slurm::common::slurm_group

  ensure_packages($slurm_master_pkgs, {'ensure' => $slurm_version})
  ensure_packages(['lua-posix'], {'ensure' => present})

  file { '/slurm':
    ensure => directory,
    owner  => 'root',
    group  => 'root',
  }

  file { ['/slurm/archive', '/slurm/spool', '/var/spool/slurm/']:
    ensure => directory,
    owner  => $slurm_user,
    group  => $slurm_group,
    require => [
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }

  file { '/var/spool/slurm/statesave/':
    ensure => directory,
    owner  => $slurm_user,
    group  => $slurm_group,
    mode   => '0755',
    require => [
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }

  file { '/etc/slurm/slurm.conf':
    source => "puppet:///modules/filestore/slurm/${cluster}/slurm.conf",
    owner  => 'root',
    group  => 'root',
  }

  file { '/etc/slurm/topology.conf':
    source => "puppet:///modules/filestore/slurm/${cluster}/topology.conf",
    owner  => 'root',
    group  => 'root',
  }
  
  file { '/etc/slurm/gres.conf':
    source => "puppet:///modules/filestore/slurm/${cluster}/gres.conf",
    owner  => 'root',
    group  => 'root',
  }

  file { '/etc/slurm/job_submit.lua':
    source => "puppet:///modules/filestore/slurm/${cluster}/job_submit.lua",
    owner  => 'root',
    group  => 'root',
    mode   => '0644',
  }

  file { '/etc/slurm/acct_gather.conf' :
    source  => 'puppet:///modules/slurm/acct_gather.conf',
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

  file { '/etc/slurm/slurmdbd.conf':
    content => template('slurm/slurmdbd.conf.erb'),
    owner   => $slurm_user,
    group   => $slurm_group,
    mode    => '0600',
    notify  => Service['slurmdbd'],
    require => [
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }

  service { 'slurmdbd':
    ensure  => running,
    enable  => true,
    require => [
      File['/etc/slurm/slurmdbd.conf'],
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }

  file { '/usr/local/sbin/slurm_restart':
    content => template('slurm/slurm_restart.erb'),
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }

  file { '/usr/local/sbin/jobstats-epilogslurmctld.sh':
    source => 'puppet:///modules/slurm/jobstats-epilogslurmctld.sh',
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }

  file { '/usr/local/bin/jobstats_mail.sh':
    source => 'puppet:///modules/slurm/jobstats_mail.sh',
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }

  file { '/usr/local/sbin/clean_orphan_jobs.sh':
    source => 'puppet:///modules/slurm/clean_orphan_jobs.sh',
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }

  service { 'slurmctld':
    ensure  => running,
    name    => $service_name,
    enable  => true,
    require => [
      File['/slurm/spool'],
      File['/etc/sysconfig/slurm'],
      File['/etc/slurm/slurm.conf'],
      File['/etc/slurm/topology.conf'],
      File['/usr/local/sbin/jobstats-epilogslurmctld.sh'],
      File['/usr/local/bin/jobstats_mail.sh'],
	  File['/etc/slurm/acct_gather.conf'],
	  File['/etc/slurm/cgroup.conf'],
	  File['/etc/slurm/gres.conf'],
      Service['slurmdbd'],
      User[$slurm_user],
      Group[$slurm_group],
    ],
  }

  cron { 'clean_orphan_jobs':
    ensure  => present,
    command => '/usr/local/sbin/clean_orphan_jobs.sh 2>&1 | logger -i -t clean_orphan_jobs',
    user    => 'root',
    minute  => '30',
    hour    => '0',
    require => File['/usr/local/sbin/clean_orphan_jobs.sh'],
  }

# Performance tuning
  sysctl { 'net.core.somaxconn':
    value => $somaxconn,
  }

  sysctl { 'net.ipv4.tcp_max_syn_backlog':
    value => $syn_backlog,
  }

  sysctl { 'fs.aio-max-nr':
    value => $aio_max_nr,
  }

#CERN suggested settings https://github.com/fast-data-transfer/fdt/blob/master/docs/doc-system-tuning.md
  sysctl { 'net.core.rmem_max':
    value => $core_rmem_max,
  }

  sysctl { 'net.core.wmem_max':
    value => $core_wmem_max,
  }

  sysctl { 'net.ipv4.tcp_rmem':
    value => $ipv4_tcp_rmem,
  }

  sysctl { 'net.ipv4.tcp_wmem':
    value => $ipv4_tcp_wmem,
  }

  sysctl { 'net.core.netdev_max_backlog':
    value => $netdev_max_backlog,
  }

  sysctl { 'net.ipv4.tcp_no_metrics_save':
    value => $tcp_no_metrics_save,
  }

  sysctl { 'net.ipv4.tcp_moderate_rcvbuf':
    value => $tcp_moderate_rcvbuf,
  }

  systemd::dropin_file { '50-ulimit.conf':
    unit    => 'slurmctld.service',
    content => template('slurm/ulimits-dropin.erb'),
  }

  systemd::dropin_file { '20-slurmctld-stdout.conf':
    unit    => 'slurmctld.service',
    source => 'puppet:///modules/slurm/stdout-dropin.conf',
  }

  systemd::dropin_file { '10-slurmctld-slurm-user.conf':
    unit    => 'slurmctld.service',
    content => template('slurm/slurm-user-dropin.erb'),
  }

  systemd::dropin_file { '10-slurmdbd-slurm-user.conf':
    unit    => 'slurmdbd.service',
    content => template('slurm/slurm-user-dropin.erb'),
  }

  if $enable_slurmrestd {
    ensure_packages('slurm-slurmrestd', {'ensure' => $slurm_version})

    group {'slurmrestd':
      ensure => 'present',
    } ~> user { 'slurmrestd':
      ensure => 'present',
      uid    => '1210',
      groups => ['slurmrestd'],
      shell  => '/sbin/nologin',
    }

    exec { 'generate_token':
      command => '/usr/bin/dd if=/dev/random of=/root/jwt_hs256.key bs=32 count=1',
      user    => 'root',
      creates => '/root/jwt_hs256.key',
      unless  => '/usr/bin/test -f /root/jwt_hs256.key'
    }

    file { '/var/spool/slurm/statesave/jwt_hs256.key':
      ensure  => 'present',
      owner   => $slurm_user,
      group   => $slurm_group,
      source  => $jwt_key,
      mode    => '0600',
      require => [
        File['/var/spool/slurm/statesave'],
        User[$slurm_user],
        Group[$slurm_group],
      ],
    }

    systemd::dropin_file { '20-slurmrestd-stdout.conf':
      unit    => 'slurmrestd.service',
      source => 'puppet:///modules/slurm/stdout-dropin.conf',
    }

    systemd::dropin_file { '10-slurmrestd-dropin.conf':
      unit   => 'slurmrestd.service',
      source => 'puppet:///modules/slurm/slurmrestd-dropin.conf',
    }

    service { 'slurmrestd':
      ensure  => running,
      enable  => true,
      require => [
        File['/etc/slurm/slurm.conf'],
        File['/var/spool/slurm/statesave/jwt_hs256.key']
      ],
    }
  }

  if $xdmod_cron {
    file { '/slurm/xdmod':
      ensure => directory,
      owner  => 'root',
      group  => 'root',
    }

    file { '/usr/local/sbin/data4xdmod.sh':
      source => 'puppet:///modules/slurm/data4xdmod.sh',
      owner  => 'root',
      group  => 'root',
      mode   => '0755',
    }

    cron { 'data4xdmod':
      command => '/usr/local/sbin/data4xdmod.sh',
      user    => 'root',
      hour    => '1',
      minute  => '10',
    }
  }
}
