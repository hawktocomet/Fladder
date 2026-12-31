"""The Flutter activity must not draw Android's duplicate native focus outline."""
from pathlib import Path
import unittest
import xml.etree.ElementTree as ET


class AndroidThemeFocusTest(unittest.TestCase):
    def test_every_flutter_activity_theme_disables_native_focus_highlight(self):
        root = Path(__file__).resolve().parents[1] / "android/app/src/main/res"
        required = {"values", "values-night", "values-v31", "values-night-v31"}
        checked = set()
        for resource in sorted(root.glob("values*/styles.xml")):
            styles = {
                style.attrib["name"]: style
                for style in ET.parse(resource).getroot().findall("style")
            }
            for name in ("LaunchTheme", "NormalTheme"):
                if name not in styles:
                    if resource.parent.name in required:
                        self.fail(f"Missing {name} in {resource}")
                    continue
                with self.subTest(resource=resource.parent.name, theme=name):
                    attribute = styles[name].find("item[@name='android:defaultFocusHighlightEnabled']")
                    self.assertIsNotNone(attribute, "Native focus highlight would cover the Flutter window")
                    self.assertEqual(attribute.text.strip(), "false")
            checked.add(resource.parent.name)
        self.assertTrue(required.issubset(checked), "Missing required light/dark Android theme variants")


if __name__ == "__main__":
    unittest.main()
