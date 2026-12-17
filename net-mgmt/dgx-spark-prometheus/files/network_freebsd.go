package collectors

import (
	"encoding/binary"
	"net"
	"strings"
	"syscall"

	"github.com/prometheus/client_golang/prometheus"
)

// monitoredPrefixes are the DGX Spark's network drivers on FreeBSD: the
// four ConnectX-7 functions (mce0-3), the Realtek LAN port (rge0) and
// the wifi (wlan). Only interfaces that are up have metrics emitted.
var monitoredPrefixes = []string{"mce", "rge", "wlan"}

// NetworkCollector collects per-interface network I/O counters.
type NetworkCollector struct {
	rxBytesDesc   *prometheus.Desc
	txBytesDesc   *prometheus.Desc
	rxPacketsDesc *prometheus.Desc
	txPacketsDesc *prometheus.Desc
}

// NewNetworkCollector creates a new NetworkCollector.
func NewNetworkCollector() *NetworkCollector {
	return &NetworkCollector{
		rxBytesDesc: prometheus.NewDesc(
			"network_receive_bytes_total",
			"Total bytes received on network interface",
			[]string{"interface"}, nil,
		),
		txBytesDesc: prometheus.NewDesc(
			"network_transmit_bytes_total",
			"Total bytes transmitted on network interface",
			[]string{"interface"}, nil,
		),
		rxPacketsDesc: prometheus.NewDesc(
			"network_receive_packets_total",
			"Total packets received on network interface",
			[]string{"interface"}, nil,
		),
		txPacketsDesc: prometheus.NewDesc(
			"network_transmit_packets_total",
			"Total packets transmitted on network interface",
			[]string{"interface"}, nil,
		),
	}
}

// Describe sends metric descriptors to the channel.
func (c *NetworkCollector) Describe(ch chan<- *prometheus.Desc) {
	ch <- c.rxBytesDesc
	ch <- c.txBytesDesc
	ch <- c.rxPacketsDesc
	ch <- c.txPacketsDesc
}

// struct if_msghdr and its struct if_data (net/if.h)
const (
	ifmTypeOff     = 3
	ifmFlagsOff    = 8
	ifmIndexOff    = 12
	ifmDataOff     = 16
	ifiIpacketsOff = ifmDataOff + 24
	ifiOpacketsOff = ifmDataOff + 40
	ifiIbytesOff   = ifmDataOff + 64
	ifiObytesOff   = ifmDataOff + 72
	ifmMinLen      = ifmDataOff + 80
)

// Collect reads the interface counters from the routing socket's
// interface list: one RTM_IFINFO message per interface. The parsing is
// done here because syscall.IfData has the layout of FreeBSD 10.
func (c *NetworkCollector) Collect(ch chan<- prometheus.Metric) {
	rib, err := syscall.RouteRIB(syscall.NET_RT_IFLIST, 0)
	if err != nil {
		return
	}
	for len(rib) >= 4 {
		l := int(binary.NativeEndian.Uint16(rib))
		if l < 4 || l > len(rib) {
			return
		}
		m := rib[:l]
		rib = rib[l:]
		if m[ifmTypeOff] != syscall.RTM_IFINFO || l < ifmMinLen {
			continue
		}
		if binary.NativeEndian.Uint32(m[ifmFlagsOff:])&syscall.IFF_UP == 0 {
			continue
		}
		ifi, err := net.InterfaceByIndex(int(binary.NativeEndian.Uint16(m[ifmIndexOff:])))
		if err != nil || !hasAnyPrefix(ifi.Name, monitoredPrefixes) {
			continue
		}
		counter := func(off int) float64 {
			return float64(binary.NativeEndian.Uint64(m[off:]))
		}
		ch <- prometheus.MustNewConstMetric(c.rxBytesDesc, prometheus.CounterValue, counter(ifiIbytesOff), ifi.Name)
		ch <- prometheus.MustNewConstMetric(c.txBytesDesc, prometheus.CounterValue, counter(ifiObytesOff), ifi.Name)
		ch <- prometheus.MustNewConstMetric(c.rxPacketsDesc, prometheus.CounterValue, counter(ifiIpacketsOff), ifi.Name)
		ch <- prometheus.MustNewConstMetric(c.txPacketsDesc, prometheus.CounterValue, counter(ifiOpacketsOff), ifi.Name)
	}
}

// hasAnyPrefix checks if s starts with any of the given prefixes.
func hasAnyPrefix(s string, prefixes []string) bool {
	for _, p := range prefixes {
		if strings.HasPrefix(s, p) {
			return true
		}
	}
	return false
}
