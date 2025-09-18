#!/usr/bin/env python3
"""
Lineblocs Ansible Playbook Test Runner
Automated testing framework for Lineblocs deployment
"""

import os
import sys
import json
import subprocess
import yaml
import logging
from datetime import datetime
from typing import Dict, List, Optional, Tuple
import argparse
import shutil

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('ansible_tests.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

class AnsibleTestRunner:
    """Main test runner class for Ansible playbook testing"""
    
    def __init__(self, config_file: str = "test_config.yml"):
        self.config = self.load_config(config_file)
        self.results = {
            'start_time': datetime.now().isoformat(),
            'tests': {},
            'summary': {
                'total': 0,
                'passed': 0,
                'failed': 0,
                'skipped': 0
            }
        }
        self.test_dir = os.path.dirname(os.path.abspath(__file__))
        
    def load_config(self, config_file: str) -> Dict:
        """Load test configuration from YAML file"""
        try:
            with open(config_file, 'r') as f:
                return yaml.safe_load(f)
        except FileNotFoundError:
            logger.warning(f"Config file {config_file} not found, using defaults")
            return self.get_default_config()
    
    def get_default_config(self) -> Dict:
        """Get default configuration"""
        return {
            'inventory': 'inventory-test.ini',
            'playbook': 'deploy.yml',
            'test_categories': [
                'syntax',
                'unit',
                'integration',
                'performance',
                'security'
            ],
            'timeout': 3600,
            'parallel': True,
            'verbose': False
        }
    
    def run_command(self, command: str, timeout: int = 300) -> Tuple[int, str, str]:
        """Run shell command and return result"""
        try:
            result = subprocess.run(
                command,
                shell=True,
                capture_output=True,
                text=True,
                timeout=timeout
            )
            return result.returncode, result.stdout, result.stderr
        except subprocess.TimeoutExpired:
            return 1, "", "Command timed out"
    
    def test_syntax(self) -> Dict:
        """Test Ansible playbook syntax"""
        logger.info("Running syntax tests...")
        
        tests = {
            'playbook_syntax': {
                'command': f"ansible-playbook --syntax-check {self.config['playbook']}",
                'description': 'Playbook syntax validation'
            },
            'ansible_lint': {
                'command': f"ansible-lint {self.config['playbook']}",
                'description': 'Ansible lint validation'
            },
            'yaml_lint': {
                'command': f"yamllint {self.config['playbook']}",
                'description': 'YAML syntax validation'
            }
        }
        
        results = {}
        for test_name, test_info in tests.items():
            logger.info(f"Running {test_name}...")
            returncode, stdout, stderr = self.run_command(test_info['command'])
            
            results[test_name] = {
                'status': 'PASS' if returncode == 0 else 'FAIL',
                'output': stdout + stderr,
                'description': test_info['description']
            }
            
            if returncode != 0:
                logger.error(f"{test_name} failed")
        
        return results
    
    def test_connectivity(self) -> Dict:
        """Test connectivity to target hosts"""
        logger.info("Running connectivity tests...")
        
        tests = {
            'ssh_ping': {
                'command': f"ansible -i {self.config['inventory']} -m ping all",
                'description': 'SSH connectivity test'
            },
            'gather_facts': {
                'command': f"ansible -i {self.config['inventory']} -m setup all",
                'description': 'Facts gathering test'
            }
        }
        
        results = {}
        for test_name, test_info in tests.items():
            logger.info(f"Running {test_name}...")
            returncode, stdout, stderr = self.run_command(test_info['command'])
            
            results[test_name] = {
                'status': 'PASS' if returncode == 0 else 'FAIL',
                'output': stdout + stderr,
                'description': test_info['description']
            }
        
        return results
    
    def test_docker(self) -> Dict:
        """Test Docker-related functionality"""
        logger.info("Running Docker tests...")
        
        tests = {
            'docker_installation': {
                'command': f"ansible-playbook -i {self.config['inventory']} --tags 'docker' --check {self.config['playbook']}",
                'description': 'Docker installation dry run'
            },
            'docker_running': {
                'command': f"ansible -i {self.config['inventory']} -m shell -a 'docker --version' all",
                'description': 'Docker version check'
            }
        }
        
        results = {}
        for test_name, test_info in tests.items():
            logger.info(f"Running {test_name}...")
            returncode, stdout, stderr = self.run_command(test_info['command'])
            
            results[test_name] = {
                'status': 'PASS' if returncode == 0 else 'FAIL',
                'output': stdout + stderr,
                'description': test_info['description']
            }
        
        return results
    
    def test_deployment(self) -> Dict:
        """Test full deployment"""
        logger.info("Running deployment tests...")
        
        tests = {
            'dry_run': {
                'command': f"ansible-playbook -i {self.config['inventory']} --check {self.config['playbook']}",
                'description': 'Deployment dry run'
            },
            'full_deployment': {
                'command': f"ansible-playbook -i {self.config['inventory']} {self.config['playbook']}",
                'description': 'Full deployment test'
            }
        }
        
        results = {}
        for test_name, test_info in tests.items():
            logger.info(f"Running {test_name}...")
            returncode, stdout, stderr = self.run_command(
                test_info['command'], 
                timeout=self.config['timeout']
            )
            
            results[test_name] = {
                'status': 'PASS' if returncode == 0 else 'FAIL',
                'output': stdout + stderr,
                'description': test_info['description'],
                'duration': 'N/A'  # TODO: Track duration
            }
        
        return results
    
    def test_security(self) -> Dict:
        """Test security configurations"""
        logger.info("Running security tests...")
        
        tests = {
            'ssh_config': {
                'command': f"ansible -i {self.config['inventory']} -m shell -a 'grep -E \"^PermitRootLogin|^PasswordAuthentication\" /etc/ssh/sshd_config' all",
                'description': 'SSH configuration security'
            },
            'firewall_status': {
                'command': f"ansible -i {self.config['inventory']} -m shell -a 'ufw status' all",
                'description': 'Firewall status check'
            },
            'env_permissions': {
                'command': f"ansible -i {self.config['inventory']} -m shell -a 'ls -la /opt/lineblocs/.env' all",
                'description': 'Environment file permissions'
            }
        }
        
        results = {}
        for test_name, test_info in tests.items():
            logger.info(f"Running {test_name}...")
            returncode, stdout, stderr = self.run_command(test_info['command'])
            
            results[test_name] = {
                'status': 'PASS' if returncode == 0 else 'FAIL',
                'output': stdout + stderr,
                'description': test_info['description']
            }
        
        return results
    
    def test_performance(self) -> Dict:
        """Test performance metrics"""
        logger.info("Running performance tests...")
        
        tests = {
            'system_resources': {
                'command': f"ansible -i {self.config['inventory']} -m shell -a 'free -h && df -h' all",
                'description': 'System resources check'
            },
            'docker_performance': {
                'command': f"ansible -i {self.config['inventory']} -m shell -a 'docker stats --no-stream' all",
                'description': 'Docker performance metrics'
            }
        }
        
        results = {}
        for test_name, test_info in tests.items():
            logger.info(f"Running {test_name}...")
            returncode, stdout, stderr = self.run_command(test_info['command'])
            
            results[test_name] = {
                'status': 'PASS' if returncode == 0 else 'FAIL',
                'output': stdout + stderr,
                'description': test_info['description']
            }
        
        return results
    
    def run_all_tests(self) -> Dict:
        """Run all test categories"""
        logger.info("Starting comprehensive test suite...")
        
        # Run syntax tests
        if 'syntax' in self.config['test_categories']:
            self.results['tests']['syntax'] = self.test_syntax()
        
        # Run connectivity tests
        if 'unit' in self.config['test_categories']:
            self.results['tests']['connectivity'] = self.test_connectivity()
            self.results['tests']['docker'] = self.test_docker()
        
        # Run integration tests
        if 'integration' in self.config['test_categories']:
            self.results['tests']['deployment'] = self.test_deployment()
        
        # Run security tests
        if 'security' in self.config['test_categories']:
            self.results['tests']['security'] = self.test_security()
        
        # Run performance tests
        if 'performance' in self.config['test_categories']:
            self.results['tests']['performance'] = self.test_performance()
        
        # Calculate summary
        self.calculate_summary()
        
        return self.results
    
    def calculate_summary(self):
        """Calculate test summary statistics"""
        total = 0
        passed = 0
        failed = 0
        skipped = 0
        
        for category, tests in self.results['tests'].items():
            for test_name, test_result in tests.items():
                total += 1
                if test_result['status'] == 'PASS':
                    passed += 1
                elif test_result['status'] == 'FAIL':
                    failed += 1
                else:
                    skipped += 1
        
        self.results['summary'] = {
            'total': total,
            'passed': passed,
            'failed': failed,
            'skipped': skipped,
            'success_rate': (passed / total * 100) if total > 0 else 0
        }
    
    def generate_report(self, output_file: str = "test_report.html"):
        """Generate HTML test report"""
        template = """
        <!DOCTYPE html>
        <html>
        <head>
            <title>Lineblocs Ansible Test Report</title>
            <style>
                body { font-family: Arial, sans-serif; margin: 20px; }
                .header { background-color: #f0f0f0; padding: 20px; border-radius: 5px; }
                .summary { margin: 20px 0; }
                .pass { color: green; font-weight: bold; }
                .fail { color: red; font-weight: bold; }
                .skip { color: orange; font-weight: bold; }
                table { border-collapse: collapse; width: 100%; margin: 10px 0; }
                th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
                th { background-color: #f2f2f2; }
                .test-output { background-color: #f9f9f9; padding: 10px; margin: 5px 0; border-radius: 3px; font-family: monospace; font-size: 12px; }
            </style>
        </head>
        <body>
            <div class="header">
                <h1>Lineblocs Ansible Test Report</h1>
                <p>Generated: {timestamp}</p>
                <p>Test Configuration: {config}</p>
            </div>
            
            <div class="summary">
                <h2>Test Summary</h2>
                <table>
                    <tr><th>Total Tests</th><th>Passed</th><th>Failed</th><th>Skipped</th><th>Success Rate</th></tr>
                    <tr>
                        <td>{total}</td>
                        <td class="pass">{passed}</td>
                        <td class="fail">{failed}</td>
                        <td class="skip">{skipped}</td>
                        <td>{success_rate:.1f}%</td>
                    </tr>
                </table>
            </div>
            
            <div class="test-details">
                <h2>Test Details</h2>
                {test_details}
            </div>
        </body>
        </html>
        """
        
        # Generate test details HTML
        test_details = ""
        for category, tests in self.results['tests'].items():
            test_details += f"<h3>{category.title()} Tests</h3>"
            test_details += "<table>"
            test_details += "<tr><th>Test Name</th><th>Status</th><th>Description</th><th>Output</th></tr>"
            
            for test_name, test_result in tests.items():
                status_class = test_result['status'].lower()
                test_details += f"""
                <tr>
                    <td>{test_name}</td>
                    <td class="{status_class}">{test_result['status']}</td>
                    <td>{test_result['description']}</td>
                    <td><pre class="test-output">{test_result['output'][:500]}{'...' if len(test_result['output']) > 500 else ''}</pre></td>
                </tr>
                """
            
            test_details += "</table>"
        
        # Generate final report
        report_content = template.format(
            timestamp=self.results['start_time'],
            config=json.dumps(self.config, indent=2),
            total=self.results['summary']['total'],
            passed=self.results['summary']['passed'],
            failed=self.results['summary']['failed'],
            skipped=self.results['summary']['skipped'],
            success_rate=self.results['summary']['success_rate'],
            test_details=test_details
        )
        
        with open(output_file, 'w') as f:
            f.write(report_content)
        
        logger.info(f"Test report generated: {output_file}")
    
    def save_results(self, output_file: str = "test_results.json"):
        """Save test results to JSON file"""
        with open(output_file, 'w') as f:
            json.dump(self.results, f, indent=2)
        
        logger.info(f"Test results saved: {output_file}")

def main():
    """Main function"""
    parser = argparse.ArgumentParser(description='Lineblocs Ansible Test Runner')
    parser.add_argument('--config', '-c', default='test_config.yml', help='Test configuration file')
    parser.add_argument('--output', '-o', default='test_report.html', help='Output report file')
    parser.add_argument('--categories', nargs='+', default=['syntax', 'unit', 'integration', 'security', 'performance'],
                       help='Test categories to run')
    parser.add_argument('--verbose', '-v', action='store_true', help='Verbose output')
    
    args = parser.parse_args()
    
    # Initialize test runner
    runner = AnsibleTestRunner(args.config)
    runner.config['test_categories'] = args.categories
    runner.config['verbose'] = args.verbose
    
    try:
        # Run all tests
        results = runner.run_all_tests()
        
        # Save results
        runner.save_results()
        runner.generate_report(args.output)
        
        # Print summary
        summary = results['summary']
        print(f"\n=== Test Summary ===")
        print(f"Total: {summary['total']}")
        print(f"Passed: {summary['passed']}")
        print(f"Failed: {summary['failed']}")
        print(f"Skipped: {summary['skipped']}")
        print(f"Success Rate: {summary['success_rate']:.1f}%")
        
        # Exit with appropriate code
        sys.exit(0 if summary['failed'] == 0 else 1)
        
    except KeyboardInterrupt:
        logger.info("Test execution interrupted by user")
        sys.exit(1)
    except Exception as e:
        logger.error(f"Test execution failed: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()