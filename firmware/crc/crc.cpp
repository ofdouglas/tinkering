#include <iostream>
#include <iomanip>
#include <cstdint>

namespace crc {

// For CRC-8 only
void printTable256(uint8_t polynomial, const char* name) {
    // Use uint32_t so that std::cout formats it correctly
    uint32_t table[256];

    for (int i = 0; i < 256; i++) {
        uint8_t value = i;
        for (int j = 0; j < 8; j++) {
            if (value & 0x80) {
                value = (value << 1U) ^ polynomial;
            } else {
                value <<= 1U;
            }
        }
        table[i] = value;
    }

    std::cout << "const uint8_t kTable" << name << "[256] = {" << std::hex << std::uppercase;
    std::cout << std::setfill('0') << std::setw(2) << "0x" << table[0];
    for (int i = 1; i < 256; i++) {
        std::cout << ", 0x" << std::setfill('0') << std::setw(2) << table[i];
    }
    std::cout << "};" << std::endl;
}

// // TODO: use link-seam injection later, so projects can have different CRC implementations

// SaeJ1850::value_type SaeJ1850::compute(util::Span<const uint8_t> input) {
//     return crcBitwise<SaeJ1850>(input);
// }

// Crc16Ccitt::value_type Crc16Ccitt::compute(util::Span<const uint8_t> input) {
//     return crcBitwise<Crc16Ccitt>(input);
// }

// uint8_t crcSaeJ1850(util::Span<const uint8_t> input) {
//     const uint8_t kPolynomial = 0x1D;
//     const uint8_t kTestBit    = 0x80;
//     uint8_t result = 0xFF;

//     for (auto x : input) {
//         result ^= x;
//         for (int i = 0; i < 8; i++) {
//             if (result & kTestBit) {
//                 result = (result << 1U) ^ kPolynomial;
//             } else {
//                 result <<= 1U;
//             }
//         }
//     }

//     return static_cast<uint8_t>(~result);
// }

}  // namespace crc

int main() {
    crc::printTable256(0x1D, "SaeJ1850");
    crc::printTable256(0x2F, "Autosar");

    return 0;
}