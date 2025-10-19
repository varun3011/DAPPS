const KittyLocal = artifacts.require("./KittyLocal.sol");
const ZombieFeeding = artifacts.require("./zombiefeeding.sol");

module.exports = async function(deployer, network, accounts) {
  // Deploy KittyLocal
  await deployer.deploy(KittyLocal);
  const kitty = await KittyLocal.deployed();

  // Mint a few sample kitties to the first account for testing
  await kitty.createKitty(123456789012345); // sample genes
  await kitty.createKitty(987654321098765);
  await kitty.createKitty(555555555555555);

  // Wire the deployed kitty contract into the existing ZombieFeeding contract
  const feeding = await ZombieFeeding.deployed();
  // call setKittyContractAddress(address) on ZombieFeeding
  if (feeding && feeding.setKittyContractAddress) {
    await feeding.setKittyContractAddress(kitty.address, { from: accounts[0] });
  }
  // write a small file with the kitty address so the frontend can read it
  const fs = require('fs');
  const out = { address: kitty.address };
  fs.writeFileSync('build/kitty-address.json', JSON.stringify(out, null, 2));
};
