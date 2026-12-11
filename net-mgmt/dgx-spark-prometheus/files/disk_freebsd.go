package collectors

import (
	"bytes"
	"encoding/binary"
	"fmt"

	"github.com/prometheus/client_golang/prometheus"
	"golang.org/x/sys/unix"
)

// DiskCollector collects disk I/O counters and root filesystem capacity.
type DiskCollector struct {
	readsDesc  *prometheus.Desc
	writesDesc *prometheus.Desc
	usedDesc   *prometheus.Desc
}

// NewDiskCollector creates a new DiskCollector.
func NewDiskCollector() *DiskCollector {
	return &DiskCollector{
		readsDesc: prometheus.NewDesc(
			"diskio_reads_completed_total",
			"Total number of completed disk read operations (use rate() in PromQL for IOPS)",
			[]string{"device"}, nil,
		),
		writesDesc: prometheus.NewDesc(
			"diskio_writes_completed_total",
			"Total number of completed disk write operations (use rate() in PromQL for IOPS)",
			[]string{"device"}, nil,
		),
		usedDesc: prometheus.NewDesc(
			"storage_used_percent",
			"Used storage capacity of / filesystem in percent",
			nil, nil,
		),
	}
}

// Describe sends metric descriptors to the channel.
func (c *DiskCollector) Describe(ch chan<- *prometheus.Desc) {
	ch <- c.readsDesc
	ch <- c.writesDesc
	ch <- c.usedDesc
}

// Collect reads disk I/O stats and root capacity, sending them to the channel.
func (c *DiskCollector) Collect(ch chan<- prometheus.Metric) {
	c.collectDiskIO(ch)
	c.collectRootCapacity(ch)
}

// struct devstat, DEVSTAT_VERSION 6, on LP64 (sys/devicestat.h)
const (
	devstatVersion    = 6
	devstatSize       = 288
	devstatNameOff    = 44
	devstatNameLen    = 16
	devstatUnitOff    = 60
	devstatOpsOff     = 96
	devstatTypeOff    = 260
	devstatTypeMask   = 0x00f
	devstatTypeIfMask = 0x0f0
	devstatTypeDirect = 0x000
	devstatTypeOther  = 0x030
	devstatTypePass   = 0x100
	devstatRead       = 1
	devstatWrite      = 2
)

// collectDiskIO reads kern.devstat.all, a generation number followed by
// one struct devstat per device, and reports the direct-access disks:
// no pass(4) devices, no md(4) or other software disks.
func (c *DiskCollector) collectDiskIO(ch chan<- prometheus.Metric) {
	if v, err := unix.SysctlUint32("kern.devstat.version"); err != nil || v != devstatVersion {
		return
	}
	buf, err := unix.SysctlRaw("kern.devstat.all")
	if err != nil || len(buf) < 8 {
		return
	}
	for b := buf[8:]; len(b) >= devstatSize; b = b[devstatSize:] {
		t := binary.NativeEndian.Uint32(b[devstatTypeOff:])
		if t&devstatTypeMask != devstatTypeDirect || t&devstatTypePass != 0 ||
			t&devstatTypeIfMask == devstatTypeOther {
			continue
		}
		name := b[devstatNameOff : devstatNameOff+devstatNameLen]
		if i := bytes.IndexByte(name, 0); i >= 0 {
			name = name[:i]
		}
		unit := int32(binary.NativeEndian.Uint32(b[devstatUnitOff:]))
		device := fmt.Sprintf("%s%d", name, unit)
		reads := binary.NativeEndian.Uint64(b[devstatOpsOff+8*devstatRead:])
		writes := binary.NativeEndian.Uint64(b[devstatOpsOff+8*devstatWrite:])

		ch <- prometheus.MustNewConstMetric(c.readsDesc, prometheus.CounterValue, float64(reads), device)
		ch <- prometheus.MustNewConstMetric(c.writesDesc, prometheus.CounterValue, float64(writes), device)
	}
}

// collectRootCapacity reports the used capacity percentage of the / filesystem.
func (c *DiskCollector) collectRootCapacity(ch chan<- prometheus.Metric) {
	var stat unix.Statfs_t
	if err := unix.Statfs("/", &stat); err != nil {
		return
	}
	total := stat.Blocks * stat.Bsize
	if total == 0 {
		return
	}
	var available uint64
	if stat.Bavail > 0 {
		available = uint64(stat.Bavail) * stat.Bsize
	}
	usedPercent := float64(total-available) / float64(total) * 100.0
	ch <- prometheus.MustNewConstMetric(c.usedDesc, prometheus.GaugeValue, usedPercent)
}
