#pragma once
/*
 * @file  eth_phy_interface.h
 * @brief Platform-independent Ethernet PHY interface.
 */

#include <cstdint>

namespace hal {

/**
 * @brief Interface for interacting with the Ethernet PHY.
 */
class EthPhyInterface {
public:
    virtual ~EthPhyInterface() = default;

    /** @brief Initializes the Ethernet PHY. */
    virtual void init() noexcept = 0;

    /** @brief Reads a register from the Ethernet PHY. */
    virtual uint16_t readRegister(uint8_t address) noexcept = 0;

    /** @brief Writes a register to the Ethernet PHY. */
    virtual void writeRegister(uint8_t address, uint16_t value) noexcept = 0;
};

}  // namespace hal