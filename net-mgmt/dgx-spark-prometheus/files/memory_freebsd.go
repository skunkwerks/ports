package collectors

import (
	"github.com/prometheus/client_golang/prometheus"
	"golang.org/x/sys/unix"
)

// MemoryCollector collects RAM total and used metrics from the vm sysctls.
type MemoryCollector struct {
	totalDesc *prometheus.Desc
	usedDesc  *prometheus.Desc
}

// NewMemoryCollector creates a new MemoryCollector.
func NewMemoryCollector() *MemoryCollector {
	return &MemoryCollector{
		totalDesc: prometheus.NewDesc(
			"memory_total_bytes",
			"Total physical RAM in bytes",
			nil, nil,
		),
		usedDesc: prometheus.NewDesc(
			"memory_used_bytes",
			"Used RAM in bytes (total - free - inactive)",
			nil, nil,
		),
	}
}

// Describe sends metric descriptors to the channel.
func (c *MemoryCollector) Describe(ch chan<- *prometheus.Desc) {
	ch <- c.totalDesc
	ch <- c.usedDesc
}

// Collect sends the memory metrics. Inactive pages are the nearest
// FreeBSD has to Linux's reclaimable page cache.
func (c *MemoryCollector) Collect(ch chan<- prometheus.Metric) {
	total, err := unix.SysctlUint64("hw.physmem")
	if err != nil {
		return
	}
	pageSize, err1 := unix.SysctlUint32("vm.stats.vm.v_page_size")
	free, err2 := unix.SysctlUint32("vm.stats.vm.v_free_count")
	inactive, err3 := unix.SysctlUint32("vm.stats.vm.v_inactive_count")
	if err1 != nil || err2 != nil || err3 != nil {
		return
	}
	avail := (uint64(free) + uint64(inactive)) * uint64(pageSize)
	used := float64(0)
	if total > avail {
		used = float64(total - avail)
	}
	ch <- prometheus.MustNewConstMetric(c.totalDesc, prometheus.GaugeValue, float64(total))
	ch <- prometheus.MustNewConstMetric(c.usedDesc, prometheus.GaugeValue, used)
}
