// S6 probe 2026-12-08 (unit 37's bearer rows) - the probe's harness. JDK only: signs an RS256 JWT {sub, exp} with a PKCS#8 private key made
// per run by openssl (never filed); writes the token to OUT (600). Prints nothing but "minted". usage: java JwtMint.java KEY_PEM SUB OUT
import java.nio.file.*; import java.security.*; import java.security.spec.*; import java.util.*;
public class JwtMint {
    public static void main(String[] a) throws Exception {
        String pem = Files.readString(Path.of(a[0])).replaceAll("-----[A-Z ]+-----", "").replaceAll("\\s", "");
        PrivateKey k = KeyFactory.getInstance("RSA").generatePrivate(new PKCS8EncodedKeySpec(Base64.getDecoder().decode(pem)));
        Base64.Encoder b = Base64.getUrlEncoder().withoutPadding();
        long exp = System.currentTimeMillis() / 1000 + 600;
        String h = b.encodeToString("{\"alg\":\"RS256\",\"typ\":\"JWT\"}".getBytes());
        String p = b.encodeToString(("{\"sub\":\"" + a[1] + "\",\"exp\":" + exp + "}").getBytes());
        Signature s = Signature.getInstance("SHA256withRSA"); s.initSign(k); s.update((h + "." + p).getBytes());
        Path out = Path.of(a[2]);
        Files.writeString(out, h + "." + p + "." + b.encodeToString(s.sign()));
        Files.setPosixFilePermissions(out, java.nio.file.attribute.PosixFilePermissions.fromString("rw-------"));
        System.out.println("minted");
    }
}
