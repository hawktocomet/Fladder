"""Regression tests for Android SDK 36 and 37 signing-certificate output."""
import unittest

from verify_android_signature import verify_output


class SignatureVerificationTest(unittest.TestCase):
    expected = "ab" * 32
    different = "cd" * 32

    def test_legacy_output(self):
        self.assertEqual(
            verify_output(f"Signer #1 certificate SHA-256 digest: {self.expected}", self.expected),
            self.expected,
        )

    def test_scheme_specific_output(self):
        output = "\n".join(
            f"{label} certificate SHA-256 digest: {self.expected}"
            for label in ("V1 Signer:", "V2 Signer:", "V3.0 Signer:", "V3.1 Signer:")
        )
        self.assertEqual(verify_output(output, self.expected), self.expected)

    def test_sdk_ranges_and_case(self):
        digest = ":".join(["AB"] * 32)
        self.assertEqual(verify_output(
            f"Signer (minSdkVersion=28, maxSdkVersion=32) certificate SHA-256 digest: {digest}",
            self.expected,
        ), self.expected)

    def test_stamp_and_public_key_are_not_application_signers(self):
        output = (
            f"Source Stamp Signer certificate SHA-256 digest: {self.different}\n"
            f"Signer #1 public key SHA-256 digest: {self.different}\n"
            f"V3.0 Signer: certificate SHA-256 digest: {self.expected}"
        )
        self.assertEqual(verify_output(output, self.expected), self.expected)
        with self.assertRaises(ValueError):
            verify_output(output.rsplit("\n", 1)[0], self.expected)

    def test_wrong_certificate(self):
        with self.assertRaises(ValueError):
            verify_output(f"V2 Signer: certificate SHA-256 digest: {self.different}", self.expected)

    def test_mixed_certificates(self):
        with self.assertRaises(ValueError):
            verify_output(
                f"V2 Signer: certificate SHA-256 digest: {self.expected}\n"
                f"V3.0 Signer: certificate SHA-256 digest: {self.different}",
                self.expected,
            )

    def test_missing_or_invalid_digest(self):
        for output in ("Verifies", "Signer #1 certificate SHA-256 digest: garbage"):
            with self.subTest(output=output), self.assertRaises(ValueError):
                verify_output(output, self.expected)


if __name__ == "__main__":
    unittest.main()
