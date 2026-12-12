import java.io.OutputStream;
import java.nio.file.Path;
import java.security.MessageDigest;
import java.security.cert.X509Certificate;
import java.util.HashSet;
import java.util.HexFormat;
import java.util.jar.JarFile;
import java.util.regex.Pattern;

class VerifyUpload {
    // Only the JAR signature machinery is outside the signed payload.
    private static final Pattern SIGNATURE = Pattern.compile(
        "META-INF/(MANIFEST\\.MF|[^/]+\\.(SF|RSA|DSA|EC))", Pattern.CASE_INSENSITIVE);
    private static final String BASE_MANIFEST = "base/manifest/AndroidManifest.xml";

    private static class Rejected extends Exception {
        Rejected(String reason) { super(reason); }
    }

    public static void main(String[] args) {
        if (args.length != 2 || !args[1].matches("(?i)([0-9a-f]{64}|([0-9a-f]{2}:){31}[0-9a-f]{2})")) {
            System.err.println("Usage: java VerifyUpload.java BUNDLE UPLOAD_CERT_SHA256");
            System.exit(2);
        }
        try {
            verify(Path.of(args[0]), HexFormat.of().parseHex(args[1].replace(":", "")));
            System.out.println("Verified AAB payload and upload signer SHA-256: " + args[1]);
        } catch (Rejected error) {
            System.err.println("Upload verification failed: " + error.getMessage());
            System.exit(1);
        } catch (Exception error) {
            // JDK exception messages can include private paths and archive entry names.
            System.err.println("Cannot verify bundle. Check file access, archive integrity and signature validity.");
            System.exit(1);
        }
    }

    static void verify(Path bundle, byte[] expected) throws Exception {
        var seen = new HashSet<String>();
        var digest = MessageDigest.getInstance("SHA-256");
        X509Certificate signer = null;
        try (var jar = new JarFile(bundle.toFile(), true)) {
            var entries = jar.entries();
            while (entries.hasMoreElements()) {
                var entry = entries.nextElement();
                var name = entry.getName();
                if (!seen.add(name)) throw new Rejected("duplicate archive entry");
                if (entry.isDirectory() || SIGNATURE.matcher(name).matches()) continue;

                // JarFile verifies digests lazily, when each stream reaches EOF.
                try (var in = jar.getInputStream(entry)) {
                    in.transferTo(OutputStream.nullOutputStream());
                }
                var signers = entry.getCodeSigners();
                if (signers == null || signers.length != 1)
                    throw new Rejected("unsigned or multiply signed payload");
                var cert = (X509Certificate) signers[0].getSignerCertPath().getCertificates().get(0);
                if (signer == null) {
                    cert.checkValidity();
                    if (!MessageDigest.isEqual(digest.digest(cert.getEncoded()), expected))
                        throw new Rejected("unexpected upload certificate");
                    signer = cert;
                } else if (!signer.equals(cert)) {
                    throw new Rejected("inconsistent upload certificates");
                }
            }
        }
        if (signer == null || !seen.contains(BASE_MANIFEST))
            throw new Rejected("missing signed base manifest");
    }
}
