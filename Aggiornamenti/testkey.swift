import Foundation
import CryptoKit
let k=Curve25519.Signing.PrivateKey()
try k.rawRepresentation.base64EncodedString().write(toFile:"test.seed", atomically:true, encoding:.utf8)
print(k.publicKey.rawRepresentation.base64EncodedString())
