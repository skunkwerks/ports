package collectors

import (
	"encoding/binary"
	"strconv"
	"strings"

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

	engineDesc      *prometheus.Desc
	sensorTempDesc  *prometheus.Desc
	clockDesc       *prometheus.Desc
	powerAvgDesc    *prometheus.Desc
	memPowerAvgDesc *prometheus.Desc
	modulePowerDesc *prometheus.Desc
	moduleAvgDesc   *prometheus.Desc
	cpuPowerDesc    *prometheus.Desc
	powerLimitDesc  *prometheus.Desc
	memTotalDesc    *prometheus.Desc
	memFreeDesc     *prometheus.Desc
	pstateDesc      *prometheus.Desc
	throttleDesc    *prometheus.Desc
	fanDesc         *prometheus.Desc
	tlimitDesc      *prometheus.Desc
	processDesc     *prometheus.Desc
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
		engineDesc: prometheus.NewDesc(
			"gpu_engine_utilization_percent",
			"GPU engine busy percentage (0-100)",
			[]string{"engine"}, nil,
		),
		sensorTempDesc: prometheus.NewDesc(
			"gpu_sensor_temperature_celsius",
			"GPU board, memory, power supply and T.Limit sensor temperatures in degrees Celsius",
			[]string{"sensor"}, nil,
		),
		clockDesc: prometheus.NewDesc(
			"gpu_clock_mhz",
			"GPU clock frequencies in MHz",
			[]string{"clock"}, nil,
		),
		powerAvgDesc: prometheus.NewDesc(
			"gpu_power_average_watts",
			"GPU power draw, averaged by the firmware, in Watts",
			nil, nil,
		),
		memPowerAvgDesc: prometheus.NewDesc(
			"gpu_memory_power_average_watts",
			"GPU memory power draw, averaged by the firmware, in Watts",
			nil, nil,
		),
		modulePowerDesc: prometheus.NewDesc(
			"module_power_watts",
			"Module (GB10 SoC) power draw in Watts",
			nil, nil,
		),
		moduleAvgDesc: prometheus.NewDesc(
			"module_power_average_watts",
			"Module (GB10 SoC) power draw, averaged by the firmware, in Watts",
			nil, nil,
		),
		cpuPowerDesc: prometheus.NewDesc(
			"cpu_power_watts",
			"CPU power draw in Watts",
			nil, nil,
		),
		powerLimitDesc: prometheus.NewDesc(
			"gpu_power_limit_watts",
			"GPU power limits and policy in Watts",
			[]string{"limit"}, nil,
		),
		memTotalDesc: prometheus.NewDesc(
			"gpu_memory_total_bytes",
			"GPU memory managed by the resource manager in bytes",
			nil, nil,
		),
		memFreeDesc: prometheus.NewDesc(
			"gpu_memory_free_bytes",
			"Free GPU memory managed by the resource manager in bytes",
			nil, nil,
		),
		pstateDesc: prometheus.NewDesc(
			"gpu_pstate",
			"GPU performance state, 0 is fastest",
			nil, nil,
		),
		throttleDesc: prometheus.NewDesc(
			"gpu_throttle_reason",
			"1 when the GPU clocks are held back for this reason",
			[]string{"reason"}, nil,
		),
		fanDesc: prometheus.NewDesc(
			"gpu_fan_rpm",
			"Fan 0 speed in RPM",
			nil, nil,
		),
		tlimitDesc: prometheus.NewDesc(
			"gpu_tlimit_celsius",
			"Degrees Celsius below the GPU slowdown point (T.Limit), negative when over",
			nil, nil,
		),
		processDesc: prometheus.NewDesc(
			"gpu_process_memory_bytes",
			"GPU memory held by a process in bytes",
			[]string{"pid", "command"}, nil,
		),
	}
}

// the bits of dev.nvidia.0.throttle_reasons
var throttleReasons = []struct {
	bit  uint64
	name string
}{
	{1, "idle"},
	{2, "application_clocks"},
	{4, "software_power_cap"},
	{8, "hardware_slowdown"},
	{16, "sync_boost"},
	{32, "software_thermal"},
	{64, "hardware_thermal"},
	{128, "power_brake"},
	{256, "display_clock"},
	{512, "board_limit"},
	{1024, "reliability"},
}

// Describe sends metric descriptors to the channel.
func (c *GPUCollector) Describe(ch chan<- *prometheus.Desc) {
	ch <- c.utilizationDesc
	ch <- c.tempDesc
	ch <- c.freqDesc
	ch <- c.powerDesc
	ch <- c.engineDesc
	ch <- c.sensorTempDesc
	ch <- c.clockDesc
	ch <- c.powerAvgDesc
	ch <- c.memPowerAvgDesc
	ch <- c.modulePowerDesc
	ch <- c.moduleAvgDesc
	ch <- c.cpuPowerDesc
	ch <- c.powerLimitDesc
	ch <- c.memTotalDesc
	ch <- c.memFreeDesc
	ch <- c.pstateDesc
	ch <- c.throttleDesc
	ch <- c.fanDesc
	ch <- c.tlimitDesc
	ch <- c.processDesc
}

// gpuSysctl reads dev.nvidia.0.<name> as an unsigned number, 32 or 64
// bits wide.
func gpuSysctl(name string) (uint64, bool) {
	buf, err := unix.SysctlRaw("dev.nvidia.0." + name)
	if err != nil {
		return 0, false
	}
	switch len(buf) {
	case 4:
		return uint64(binary.NativeEndian.Uint32(buf)), true
	case 8:
		return binary.NativeEndian.Uint64(buf), true
	}
	return 0, false
}

// gpuCelsius reads a temperature, which the module keeps in tenths of a
// kelvin.
func gpuCelsius(name string) (float64, bool) {
	dk, ok := gpuSysctl(name)
	if !ok {
		return 0, false
	}
	return float64(int32(dk))/10.0 - 273.15, true
}

// gpuWatts reads a power, which the module keeps in milliwatts.
func gpuWatts(name string) (float64, bool) {
	mw, ok := gpuSysctl(name)
	if !ok {
		return 0, false
	}
	return float64(mw) / 1000.0, true
}

// Collect sends the GPU metrics. Without nvidia_sensors.ko loaded none
// are emitted, and a sysctl the module lacks is skipped.
func (c *GPUCollector) Collect(ch chan<- prometheus.Metric) {
	util, ok := gpuSysctl("utilization")
	if !ok {
		return
	}
	gauge := func(d *prometheus.Desc, v float64, labels ...string) {
		ch <- prometheus.MustNewConstMetric(d, prometheus.GaugeValue, v, labels...)
	}
	gauge(c.utilizationDesc, float64(util))
	if v, ok := gpuCelsius("temperature"); ok {
		gauge(c.tempDesc, v)
	}
	if v, ok := gpuSysctl("clock_graphics"); ok {
		gauge(c.freqDesc, float64(v))
	}
	if v, ok := gpuWatts("power"); ok {
		gauge(c.powerDesc, v)
	}

	for _, e := range []string{"memory", "encoder", "decoder", "jpeg", "ofa"} {
		if v, ok := gpuSysctl("utilization_" + e); ok {
			gauge(c.engineDesc, float64(v), e)
		}
	}
	for _, s := range []string{"board", "hbm", "memory", "power_supply", "tlimit"} {
		if v, ok := gpuCelsius("temperature_" + s); ok {
			gauge(c.sensorTempDesc, v, s)
		}
	}
	for _, k := range []string{"graphics", "memory", "sm", "video"} {
		if v, ok := gpuSysctl("clock_" + k); ok {
			gauge(c.clockDesc, float64(v), k)
		}
	}
	for _, p := range []struct {
		d    *prometheus.Desc
		name string
	}{
		{c.powerAvgDesc, "power_average"},
		{c.memPowerAvgDesc, "power_average_memory"},
		{c.modulePowerDesc, "power_module"},
		{c.moduleAvgDesc, "power_average_module"},
		{c.cpuPowerDesc, "power_cpu"},
	} {
		if v, ok := gpuWatts(p.name); ok {
			gauge(p.d, v)
		}
	}
	for _, l := range []string{"enforced", "requested"} {
		if v, ok := gpuWatts("power_limit_" + l); ok {
			gauge(c.powerLimitDesc, v, l)
		}
	}
	if v, ok := gpuWatts("power_tgp"); ok {
		gauge(c.powerLimitDesc, v, "tgp")
	}
	if v, ok := gpuSysctl("memory_total"); ok {
		gauge(c.memTotalDesc, float64(v))
	}
	if v, ok := gpuSysctl("memory_free"); ok {
		gauge(c.memFreeDesc, float64(v))
	}
	if v, ok := gpuSysctl("pstate"); ok {
		gauge(c.pstateDesc, float64(v))
	}
	if mask, ok := gpuSysctl("throttle_reasons"); ok {
		for _, r := range throttleReasons {
			v := 0.0
			if mask&r.bit != 0 {
				v = 1
			}
			gauge(c.throttleDesc, v, r.name)
		}
	}
	if v, ok := gpuSysctl("fan_rpm"); ok {
		gauge(c.fanDesc, float64(v))
	}
	if v, ok := gpuCelsius("tlimit"); ok {
		gauge(c.tlimitDesc, v)
	}
	c.collectProcesses(gauge)
}

// collectProcesses reads dev.nvidia.0.processes, one pid:command:bytes
// for each process that holds GPU memory, split by spaces, commas or
// lines. The command may hold a colon, so pid is the first field and
// bytes the last.
func (c *GPUCollector) collectProcesses(gauge func(*prometheus.Desc, float64, ...string)) {
	s, err := unix.Sysctl("dev.nvidia.0.processes")
	if err != nil {
		return
	}
	for _, entry := range strings.FieldsFunc(s, func(r rune) bool {
		return r == ' ' || r == ',' || r == '\n'
	}) {
		first := strings.IndexByte(entry, ':')
		last := strings.LastIndexByte(entry, ':')
		if first < 0 || first == last {
			continue
		}
		bytes, err := strconv.ParseUint(entry[last+1:], 10, 64)
		if err != nil {
			continue
		}
		gauge(c.processDesc, float64(bytes), entry[:first], entry[first+1:last])
	}
}
