# slurm::submit includes everything needed for submit hosts
class slurm::submit {
  include slurm::common

  ensure_packages('slurm-sackd', {'ensure' => $slurm_version})

  file { '/usr/local/bin/watch':
    source  => 'puppet:///modules/slurm/watch',
    owner   => 'root',
    group   => 'root',
    mode    => '0755',
  }
}
