import unittest
from run_volume_namespace import verify_namespace


class NetworkTests(unittest.TestCase):
    def test_new_namespace(self):
        verify_namespace("old", "new", "header\nheader\n lo: 0", "Iface Destination")

    def test_reject_host_or_routes(self):
        for current, devices, routes in [
            ("old", "lo: 0", "Iface"), ("new", "lo: 0\neth0: 0", "Iface"),
            ("new", "lo: 0", "Iface\neth0 00000000"), ("new", "", "Iface"),
            ("new", "lo: 0", "")
        ]:
            with self.subTest(current=current, devices=devices, routes=routes):
                with self.assertRaises(RuntimeError):
                    verify_namespace("old", current, "header\nheader\n" + devices, routes)


if __name__ == "__main__":
    unittest.main()
