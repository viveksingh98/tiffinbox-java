import java.nio.ByteBuffer;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermissions;
import java.security.SecureRandom;
import java.util.Locale;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

/**
 * Course 10, unit 12: a test authenticator for the terminal - no phone, no QR code, no library. RFC 6238 by hand, the same check as
 * TiffinBoxTotp (HMAC-SHA1, a 30-second step, six digits). Run it from c10-tiffinbox with the JDK alone (a single-file program):
 * <pre>
 *   java scripts/TotpCode.java --new secrets/tiffinbox/totp/asha   enrol: 20 random bytes as base32 into the file, mode 600, never printed
 *   java scripts/TotpCode.java secrets/tiffinbox/totp/asha         the code for this step, what a phone app would show
 * </pre>
 */
public class TotpCode {

    private static final String ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";

    public static void main(String[] args) throws Exception {
        if (args.length == 2 && args[0].equals("--new")) { enrol(Path.of(args[1])); return; }
        if (args.length != 1) { System.err.println("usage: java scripts/TotpCode.java [--new] secrets/tiffinbox/totp/<name>"); System.exit(2); }
        byte[] key = base32(Files.readString(Path.of(args[0])).strip());
        System.out.printf("%06d%n", code(key, System.currentTimeMillis() / 1000 / 30));
    }

    private static void enrol(Path file) throws Exception {
        if (Files.exists(file)) { System.err.println(file + " exists - a new secret would undo the enrolment; delete it first"); System.exit(1); }
        Files.createDirectories(file.toAbsolutePath().getParent());
        byte[] random = new byte[20];
        new SecureRandom().nextBytes(random);
        StringBuilder secret = new StringBuilder();
        int buffer = 0, bits = 0;
        for (byte b : random) {
            buffer = (buffer << 8) | (b & 0xff);
            bits += 8;
            while (bits >= 5) { secret.append(ALPHABET.charAt((buffer >> (bits - 5)) & 31)); bits -= 5; }
        }
        Files.createFile(file, PosixFilePermissions.asFileAttribute(PosixFilePermissions.fromString("rw-------")));
        Files.writeString(file, secret);   // no trailing newline
        System.out.println("enrolled: " + file + " (base32, " + secret.length() + " characters, mode 600) - the secret is never printed");
    }

    private static int code(byte[] key, long step) throws Exception {
        Mac mac = Mac.getInstance("HmacSHA1");
        mac.init(new SecretKeySpec(key, "HmacSHA1"));
        byte[] h = mac.doFinal(ByteBuffer.allocate(8).putLong(step).array());
        int o = h[h.length - 1] & 0x0f;
        int bin = ((h[o] & 0x7f) << 24) | ((h[o + 1] & 0xff) << 16) | ((h[o + 2] & 0xff) << 8) | (h[o + 3] & 0xff);
        return bin % 1_000_000;
    }

    private static byte[] base32(String s) {
        ByteBuffer out = ByteBuffer.allocate(s.length() * 5 / 8 + 1);
        int buffer = 0, bits = 0;
        for (char c : s.toUpperCase(Locale.ROOT).toCharArray()) {
            if (c == '=' || c == ' ') continue;
            int v = ALPHABET.indexOf(c);
            if (v < 0) throw new IllegalArgumentException("not base32");
            buffer = (buffer << 5) | v;
            bits += 5;
            if (bits >= 8) { out.put((byte) (buffer >> (bits - 8))); bits -= 8; }
        }
        byte[] b = new byte[out.position()];
        out.flip().get(b);
        return b;
    }
}
