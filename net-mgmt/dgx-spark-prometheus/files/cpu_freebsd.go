package collectors

import (
	"encoding/binary"
	"fmt"
	"strings"
	"sync"

	"github.com/prometheus/client_golang/prometheus"
	"golang.org/x/sys/unix"
)

// CPUCollector collects CPU usage, temperature, and frequency metrics.
type CPUCollector struct {
	usageDesc *prometheus.Desc
	tempDesc  *prometheus.Desc
	freqDesc  *prometheus.Desc
	zoneDesc  *prometheus.Desc

	mu        sync.Mutex
	prevIdle  uint64
	prevTotal uint64
}

// NewCPUCollector creates a new CPUCollector.
func NewCPUCollector() *CPUCollector {
	return &CPUCollector{
		usageDesc: prometheus.NewDesc(
			"cpu_usage_percent",
			"CPU usage percentage (0-100)",
			nil, nil,
		),
		tempDesc: prometheus.NewDesc(
			"cpu_temperature_celsius",
			"CPU temperature in degrees Celsius",
			nil, nil,
		),
		freqDesc: prometheus.NewDesc(
			"cpu_frequency_mhz",
			"Average CPU core frequency in MHz, as requested from the firmware (CPPC), not measured",
			nil, nil,
		),
		zoneDesc: prometheus.NewDesc(
			"thermal_zone_temperature_celsius",
			"ACPI thermal zone temperature in degrees Celsius",
			[]string{"zone"}, nil,
		),
	}
}

// Describe sends metric descriptors to the channel.
func (c *CPUCollector) Describe(ch chan<- *prometheus.Desc) {
	ch <- c.usageDesc
	ch <- c.tempDesc
	ch <- c.freqDesc
	ch <- c.zoneDesc
}

// Collect reads current CPU metrics and sends them to the channel.
func (c *CPUCollector) Collect(ch chan<- prometheus.Metric) {
	if usage, ok := c.readCPUUsage(); ok {
		ch <- prometheus.MustNewConstMetric(c.usageDesc, prometheus.GaugeValue, usage)
	}
	if temp, ok := readCPUTemperature(); ok {
		ch <- prometheus.MustNewConstMetric(c.tempDesc, prometheus.GaugeValue, temp)
	}
	if freq, ok := readCPUFrequency(); ok {
		ch <- prometheus.MustNewConstMetric(c.freqDesc, prometheus.GaugeValue, freq)
	}
	for i := 0; i < 16; i++ {
		loc, err := unix.Sysctl(fmt.Sprintf("dev.acpi_tz.%d.%%location", i))
		if err != nil {
			break
		}
		if temp, ok := readThermalZone(i); ok {
			ch <- prometheus.MustNewConstMetric(c.zoneDesc, prometheus.GaugeValue, temp, zoneName(i, loc))
		}
	}
}

// zoneName returns the ACPI name of a thermal zone, TGPU from
// handle=\_TZ_.TGPU, or tzN when the location has none.
func zoneName(n int, loc string) string {
	if i := strings.LastIndexByte(loc, '.'); i >= 0 && i+1 < len(loc) {
		return loc[i+1:]
	}
	return fmt.Sprintf("tz%d", n)
}

// readCPUUsage computes CPU usage from kern.cp_time deltas: user, nice,
// sys, intr and idle ticks summed over all CPUs. The first scrape after
// startup returns 0.
func (c *CPUCollector) readCPUUsage() (float64, bool) {
	buf, err := unix.SysctlRaw("kern.cp_time")
	if err != nil || len(buf) < 5*8 {
		return 0, false
	}
	var total uint64
	for i := 0; i < 5; i++ {
		total += binary.NativeEndian.Uint64(buf[i*8:])
	}
	idle := binary.NativeEndian.Uint64(buf[4*8:])

	c.mu.Lock()
	prevTotal, prevIdle := c.prevTotal, c.prevIdle
	c.prevTotal, c.prevIdle = total, idle
	c.mu.Unlock()

	if prevTotal == 0 || total == prevTotal {
		return 0, true
	}
	totalDelta := total - prevTotal
	idleDelta := idle - prevIdle
	return float64(totalDelta-idleDelta) / float64(totalDelta) * 100.0, true
}

// readCPUTemperature reads the SoC ACPI thermal zone (\_TZ_.TSOC on the
// DGX Spark), falling back to zone 0.
func readCPUTemperature() (float64, bool) {
	for i := 0; i < 16; i++ {
		loc, err := unix.Sysctl(fmt.Sprintf("dev.acpi_tz.%d.%%location", i))
		if err != nil {
			break
		}
		if strings.Contains(strings.ToLower(loc), "soc") {
			return readThermalZone(i)
		}
	}
	return readThermalZone(0)
}

// readThermalZone returns hw.acpi.thermal.tzN.temperature, which the
// kernel keeps in tenths of a kelvin.
func readThermalZone(n int) (float64, bool) {
	dk, err := unix.SysctlUint32(fmt.Sprintf("hw.acpi.thermal.tz%d.temperature", n))
	if err != nil {
		return 0, false
	}
	return float64(int32(dk))/10.0 - 273.15, true
}

// readCPUFrequency returns the average of dev.cpu.N.freq (MHz) over all
// CPUs that have cpufreq.
func readCPUFrequency() (float64, bool) {
	ncpu, err := unix.SysctlUint32("hw.ncpu")
	if err != nil {
		return 0, false
	}
	var total float64
	count := 0
	for i := 0; i < int(ncpu); i++ {
		f, err := unix.SysctlUint32(fmt.Sprintf("dev.cpu.%d.freq", i))
		if err != nil {
			continue
		}
		total += float64(int32(f))
		count++
	}
	if count == 0 {
		return 0, false
	}
	return total / float64(count), true
}
