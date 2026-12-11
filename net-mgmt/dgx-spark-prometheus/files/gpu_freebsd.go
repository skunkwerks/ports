package collectors

import (
	"github.com/prometheus/client_golang/prometheus"
	"golang.org/x/sys/unix"
)

// GPUCollector collects GPU metrics from the dev.nvidia.0 sysctls of
// nvidia_sensors.ko. FreeBSD has no nvidia-smi on arm64.
type GPUCollector struct {
	utilizationDesc *prometheus.Desc
	tempDesc        *prometheus.Desc
	freqDesc        *prometheus.Desc
	powerDesc       *prometheus.Desc
}

// NewGPUCollector creates a new GPUCollector.
func NewGPUCollector() *GPUCollector {
	return &GPUCollector{
		utilizationDesc: prometheus.NewDesc(
			"gpu_utilization_percent",
			"GPU (GB10) utilization percentage (0-100)",
			nil, nil,
		),
		tempDesc: prometheus.NewDesc(
			"gpu_temperature_celsius",
			"GPU temperature in degrees Celsius",
			nil, nil,
		),
		freqDesc: prometheus.NewDesc(
			"gpu_frequency_mhz",
			"GPU graphics clock frequency in MHz",
			nil, nil,
		),
		powerDesc: prometheus.NewDesc(
			"gpu_power_watts",
			"GPU power consumption in Watts",
			nil, nil,
		),
	}
}

// Describe sends metric descriptors to the channel.
func (c *GPUCollector) Describe(ch chan<- *prometheus.Desc) {
	ch <- c.utilizationDesc
	ch <- c.tempDesc
	ch <- c.freqDesc
	ch <- c.powerDesc
}

// Collect sends the GPU metrics. Without nvidia_sensors.ko loaded none
// are emitted.
func (c *GPUCollector) Collect(ch chan<- prometheus.Metric) {
	util, err := unix.SysctlUint32("dev.nvidia.0.utilization")
	if err != nil {
		return
	}
	ch <- prometheus.MustNewConstMetric(c.utilizationDesc, prometheus.GaugeValue, float64(util))
	// temperature is in tenths of a kelvin, power in milliwatts
	if dk, err := unix.SysctlUint32("dev.nvidia.0.temperature"); err == nil {
		ch <- prometheus.MustNewConstMetric(c.tempDesc, prometheus.GaugeValue, float64(int32(dk))/10.0-273.15)
	}
	if mhz, err := unix.SysctlUint32("dev.nvidia.0.clock_graphics"); err == nil {
		ch <- prometheus.MustNewConstMetric(c.freqDesc, prometheus.GaugeValue, float64(mhz))
	}
	if mw, err := unix.SysctlUint32("dev.nvidia.0.power"); err == nil {
		ch <- prometheus.MustNewConstMetric(c.powerDesc, prometheus.GaugeValue, float64(mw)/1000.0)
	}
}
