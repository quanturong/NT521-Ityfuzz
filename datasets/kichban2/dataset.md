### Carrot
**Vulnerability: Arbitrary Call; Time Take: 0h-1m-46s; Corpus Count: 370**

Run
```
anvil --fork-url https://rpc.ankr.com/bsc/2bfdca5df66d536bdbaacb0fe7813b9e14296d66a183e5f5d936c0ba943bef0a --fork-block-number 22055611 --no-rate-limit
ityfuzz evm -t 0x55d398326f99059fF775485246999027B3197955,0x6863b549bf730863157318df4496eD111aDFA64f,0xcFF086EaD392CcB39C49eCda8C974ad5238452aC,0x5575406ef6b15eec1986c412b9fbe144522c45ae,0x6863b549bf730863157318df4496ed111adfa64f -f -c local
```

### AES
**Vulnerability: Imbalanced Uniswap Pair; Time Take: 0h-0m-32s; Corpus Count: 296**

Run
```
anvil --fork-url https://rpc.ankr.com/bsc/2bfdca5df66d536bdbaacb0fe7813b9e14296d66a183e5f5d936c0ba943bef0a --fork-block-number 23695904 --no-rate-limit
ityfuzz evm -t 0x55d398326f99059fF775485246999027B3197955,0x40eD17221b3B2D8455F4F1a05CAc6b77c5f707e3,0xdDc0CFF76bcC0ee14c3e73aF630C029fe020F907 -f -c local
```

### MintoFinance
**Vulnerability: Arbitrary Call; Time Take: 0h-8m-22s; Corpus Count: 954**

Run
```
anvil --fork-url https://rpc.ankr.com/bsc/2bfdca5df66d536bdbaacb0fe7813b9e14296d66a183e5f5d936c0ba943bef0a --fork-block-number 30214253 --no-rate-limit
ityfuzz evm -t 0x55d398326f99059fF775485246999027B3197955,0x0d116ed40831fef8e21ece57c8455ae3b1e4041b,0xdbf1c56b2ad121fe705f9b68225378aa6784f3e5,0xDbF1C56b2aD121Fe705f9b68225378aa6784f3e5,0x13f4EA83D0bd40E75C8222255bc855a974568Dd4,0x410a56541bD912F9B60943fcB344f1E3D6F09567,0xba91db0b31d60c45e0b03e6d515e45fcabc7b1cd -f -c local
```

### EGD-Finance
**Vulnerability: Fund Loss; Time Take: 0h-2m-32s; Corpus Count: 440**

Run
```
anvil --fork-url https://rpc.ankr.com/bsc/2bfdca5df66d536bdbaacb0fe7813b9e14296d66a183e5f5d936c0ba943bef0a --fork-block-number 20245522 --no-rate-limit
ityfuzz evm -t 0x55d398326f99059fF775485246999027B3197955,0x202b233735bF743FA31abb8f71e641970161bF98,0xa361433E409Adac1f87CDF133127585F8a93c67d,0x16b9a82891338f9bA80E2D6970FddA79D1eb0daE,0x34Bd6Dba456Bc31c2b3393e499fa10bED32a9370,0xc30808d9373093fbfcec9e026457c6a9dab706a7,0x34bd6dba456bc31c2b3393e499fa10bed32a9370,0x93c175439726797dcee24d08e4ac9164e88e7aee -f -c local
```

### ApeDAO
**Vulnerability: Imbalanced Uniswap Pair; Time Take: 0h-1m-54s; Corpus Count: 507**

Run
```
anvil --fork-url https://rpc.ankr.com/bsc/2bfdca5df66d536bdbaacb0fe7813b9e14296d66a183e5f5d936c0ba943bef0a --fork-block-number 30072293 --no-rate-limit
ityfuzz evm -t 0x81917eb96b397dFb1C6000d28A5bc08c0f05fC1d,0x55d398326f99059fF775485246999027B3197955,0x45aa258ad08eeeb841c1c02eca7658f9dd4779c0,0xb47955b5b7eaf49c815ebc389850eb576c460092,0xee2a9D05B943C1F33f3920C750Ac88F74D0220c3,0xB47955B5B7EAF49C815EBc389850eb576C460092 -f -c local
```

### HEALTH
**Vulnerability: Imbalanced Uniswap Pair; Time Take: 0h-0m-56s; Corpus Count: 289**

Run
```
anvil --fork-url https://rpc.ankr.com/bsc/2bfdca5df66d536bdbaacb0fe7813b9e14296d66a183e5f5d936c0ba943bef0a --fork-block-number 22337425 --no-rate-limit
ityfuzz evm -t 0xF375709DbdE84D800642168c2e8bA751368e8D32,0xbb4CdB9CBd36B01bD1cBaEBF2De08d9173bc095c,0x32B166e082993Af6598a89397E82e123ca44e74E,0x0fe261aeE0d1C4DFdDee4102E82Dd425999065F4 -f -c local
```