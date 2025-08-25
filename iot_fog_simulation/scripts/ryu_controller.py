#!/usr/bin/env python3
from ryu.base import app_manager
from ryu.controller import ofp_event
from ryu.controller.handler import CONFIG_DISPATCHER, MAIN_DISPATCHER
from ryu.controller.handler import set_ev_cls
from ryu.ofproto import ofproto_v1_3
from ryu.lib.packet import packet, ethernet, ether_types, ipv4
import json
import csv
import random
import threading
import time

class FogSDNController(app_manager.RyuApp):
    OFP_VERSIONS = [ofproto_v1_3.OFP_VERSION]

    def __init__(self, *args, **kwargs):
        super(FogSDNController, self).__init__(*args, **kwargs)
        self.mac_to_port = {}
        self.k_value = self.calculate_k_constant()
        self.fog_switches = {}  # datapath_id -> switch info
        self.flow_rules = []
        
        # Start background thread for rule management
        self.rule_thread = threading.Thread(target=self.manage_flow_rules)
        self.rule_thread.daemon = True
        self.rule_thread.start()

    def calculate_k_constant(self):
        """Calculate k constant for fog traffic return (0<k<1)"""
        base_k = 0.7
        network_load_factor = random.uniform(0.8, 1.2)
        k = base_k / network_load_factor
        return min(max(k, 0.1), 0.9)

    @set_ev_cls(ofp_event.EventOFPSwitchFeatures, CONFIG_DISPATCHER)
    def switch_features_handler(self, ev):
        """Handle switch connection"""
        datapath = ev.msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser

        # Install table-miss flow entry
        match = parser.OFPMatch()
        actions = [parser.OFPActionOutput(ofproto.OFPP_CONTROLLER,
                                        ofproto.OFPCML_NO_BUFFER)]
        self.add_flow(datapath, 0, match, actions)
        
        # Register switch
        self.fog_switches[datapath.id] = {
            'datapath': datapath,
            'ports': {},
            'flows': 0
        }
        
        self.logger.info("Switch %s connected", datapath.id)

    def add_flow(self, datapath, priority, match, actions, buffer_id=None):
        """Add flow entry to switch"""
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser

        inst = [parser.OFPInstructionActions(ofproto.OFPIT_APPLY_ACTIONS, actions)]
        
        if buffer_id:
            mod = parser.OFPFlowMod(datapath=datapath, buffer_id=buffer_id,
                                  priority=priority, match=match, instructions=inst)
        else:
            mod = parser.OFPFlowMod(datapath=datapath, priority=priority,
                                  match=match, instructions=inst)
        datapath.send_msg(mod)

    @set_ev_cls(ofp_event.EventOFPPacketIn, MAIN_DISPATCHER)
    def packet_in_handler(self, ev):
        """Handle packet-in events"""
        msg = ev.msg
        datapath = msg.datapath
        ofproto = datapath.ofproto
        parser = datapath.ofproto_parser
        in_port = msg.match['in_port']

        pkt = packet.Packet(msg.data)
        eth = pkt.get_protocols(ethernet.ethernet)[0]

        if eth.ethertype == ether_types.ETH_TYPE_LLDP:
            return

        dst = eth.dst
        src = eth.src
        dpid = datapath.id

        self.mac_to_port.setdefault(dpid, {})
        self.mac_to_port[dpid][src] = in_port

        # Apply fog logic for IoT traffic
        if self.is_iot_traffic(pkt):
            self.handle_iot_packet(datapath, pkt, in_port, src, dst)
            return

        # Normal switching logic
        if dst in self.mac_to_port[dpid]:
            out_port = self.mac_to_port[dpid][dst]
        else:
            out_port = ofproto.OFPP_FLOOD

        actions = [parser.OFPActionOutput(out_port)]

        if out_port != ofproto.OFPP_FLOOD:
            match = parser.OFPMatch(in_port=in_port, eth_dst=dst, eth_src=src)
            self.add_flow(datapath, 1, match, actions)

        data = None
        if msg.buffer_id == ofproto.OFP_NO_BUFFER:
            data = msg.data

        out = parser.OFPPacketOut(datapath=datapath, buffer_id=msg.buffer_id,
                                in_port=in_port, actions=actions, data=data)
        datapath.send_msg(out)

    def is_iot_traffic(self, pkt):
        """Identify IoT traffic packets"""
        ip = pkt.get_protocol(ipv4.ipv4)
        if ip:
            # Check if source IP is in IoT range (simulate)
            src_ip = ip.src
            return src_ip.startswith('192.168.1.')  # IoT subnet
        return False

    def handle_iot_packet(self, datapath, pkt, in_port, src, dst):
        """Handle IoT packets with fog logic"""
        parser = datapath.ofproto_parser
        ofproto = datapath.ofproto
        
        # Fog offloading decision
        fog_probability = random.uniform(0.1, 0.8)
        
        if random.random() < fog_probability:
            # Route to fog node (port 2)
            out_port = 2
            self.logger.info("Packet from %s routed to fog", src)
        else:
            # Route directly to cloud (port 3)
            out_port = 3
            self.logger.info("Packet from %s routed to cloud", src)

        actions = [parser.OFPActionOutput(out_port)]
        
        # Install flow rule
        match = parser.OFPMatch(in_port=in_port, eth_src=src)
        self.add_flow(datapath, 10, match, actions)
        
        # Send packet
        data = None
        out = parser.OFPPacketOut(datapath=datapath, buffer_id=ofproto.OFP_NO_BUFFER,
                                in_port=in_port, actions=actions, data=pkt.data)
        datapath.send_msg(out)

    def create_iot_flow_rules(self):
        """Create flow rules for IoT nodes"""
        rules = []
        
        for i in range(100):
            rule = {
                'rule_id': i + 1,
                'node_id': f'node_{i+1:03d}',
                'src_mac': f'00:00:00:00:00:{i+1:02x}',
                'priority': random.randint(10, 100),
                'action': 'fog_or_cloud',
                'fog_probability': random.uniform(0.1, 0.8),
                'drop_probability': random.uniform(0.01, 0.1)
            }
            rules.append(rule)
        
        # Save flow rules
        with open('config/ryu_flow_rules.csv', 'w', newline='') as csvfile:
            fieldnames = ['rule_id', 'node_id', 'src_mac', 'priority', 
                         'action', 'fog_probability', 'drop_probability']
            writer = csv.DictWriter(csvfile, fieldnames=fieldnames)
            writer.writeheader()
            writer.writerows(rules)
        
        self.flow_rules = rules
        return rules

    def manage_flow_rules(self):
        """Background thread to manage flow rules"""
        while True:
            time.sleep(30)  # Update every 30 seconds
            
            # Recalculate k constant
            self.k_value = self.calculate_k_constant()
            
            # Update flow rules if needed
            self.create_iot_flow_rules()
            
            # Save network state
            self.save_network_state()

    def save_network_state(self):
        """Save current network state"""
        state = {
            'k_constant': self.k_value,
            'switches': list(self.fog_switches.keys()),
            'total_flows': sum(sw['flows'] for sw in self.fog_switches.values()),
            'controller_info': {
                'type': 'Ryu',
                'version': '4.34',
                'openflow_version': '1.3'
            }
        }
        
        with open('config/ryu_network_state.json', 'w') as f:
            json.dump(state, f, indent=2)

# Standalone runner for testing
if __name__ == "__main__":
    controller = FogSDNController()
    controller.create_iot_flow_rules()
    controller.save_network_state()
    print(f"Ryu Controller initialized with k={controller.k_value:.3f}")
