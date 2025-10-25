const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SportsBetting", function () {
  let sportsBetting;
  let owner;
  let oracle1;
  let bettor1;
  let bettor2;

  beforeEach(async function () {
    [owner, oracle1, bettor1, bettor2] = await ethers.getSigners();

    const SportsBetting = await ethers.getContractFactory("SportsBetting");
    sportsBetting = await SportsBetting.deploy(
      500, // 5% house edge
      ethers.utils.parseEther("0.001"), // min bet
      ethers.utils.parseEther("10") // max bet
    );
    await sportsBetting.deployed();
  });

  describe("Oracle Management", function () {
    it("Should add oracle", async function () {
      await expect(
        sportsBetting.connect(owner).addOracle(oracle1.address)
      )
        .to.emit(sportsBetting, "OracleAdded")
        .withArgs(oracle1.address);

      expect(await sportsBetting.isOracle(oracle1.address)).to.be.true;
    });

    it("Should fail to add oracle by non-owner", async function () {
      await expect(
        sportsBetting.connect(bettor1).addOracle(oracle1.address)
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });
  });

  describe("Match Management", function () {
    beforeEach(async function () {
      await sportsBetting.connect(owner).addOracle(oracle1.address);
    });

    it("Should create match", async function () {
      const matchTime = Math.floor(Date.now() / 1000) + 3600; // 1 hour from now
      
      await expect(
        sportsBetting.connect(oracle1).createMatch(
          "Team A",
          "Team B",
          matchTime,
          200, // 2:1 odds
          200, // 2:1 odds
          300  // 3:1 odds
        )
      )
        .to.emit(sportsBetting, "MatchCreated")
        .withArgs(0, "Team A", "Team B");

      const match = await sportsBetting.matches(0);
      expect(match.homeTeam).to.equal("Team A");
      expect(match.awayTeam).to.equal("Team B");
    });

    it("Should fail to create match by non-oracle", async function () {
      const matchTime = Math.floor(Date.now() / 1000) + 3600;
      
      await expect(
        sportsBetting.connect(bettor1).createMatch(
          "Team A",
          "Team B",
          matchTime,
          200,
          200,
          300
        )
      ).to.be.revertedWith("Not authorized oracle");
    });
  });

  describe("Betting", function () {
    beforeEach(async function () {
      await sportsBetting.connect(owner).addOracle(oracle1.address);
      
      const matchTime = Math.floor(Date.now() / 1000) + 3600;
      await sportsBetting.connect(oracle1).createMatch(
        "Team A",
        "Team B",
        matchTime,
        200,
        200,
        300
      );
    });

    it("Should place bet", async function () {
      const betAmount = ethers.utils.parseEther("0.1");
      
      await expect(
        sportsBetting.connect(bettor1).placeBet(0, 0, { value: betAmount }) // 0 = HomeWin
      )
        .to.emit(sportsBetting, "BetPlaced")
        .withArgs(0, bettor1.address, 0, 0);

      const bet = await sportsBetting.bets(0);
      expect(bet.bettor).to.equal(bettor1.address);
      expect(bet.amount).to.equal(betAmount);
    });

    it("Should fail to place bet with insufficient amount", async function () {
      const insufficientAmount = ethers.utils.parseEther("0.0005");
      
      await expect(
        sportsBetting.connect(bettor1).placeBet(0, 0, { value: insufficientAmount })
      ).to.be.revertedWith("Bet amount too low");
    });
  });

  describe("Match Settlement", function () {
    beforeEach(async function () {
      await sportsBetting.connect(owner).addOracle(oracle1.address);
      
      const matchTime = Math.floor(Date.now() / 1000) + 3600;
      await sportsBetting.connect(oracle1).createMatch(
        "Team A",
        "Team B",
        matchTime,
        200,
        200,
        300
      );
      
      const betAmount = ethers.utils.parseEther("0.1");
      await sportsBetting.connect(bettor1).placeBet(0, 0, { value: betAmount });
    });

    it("Should settle match", async function () {
      await expect(
        sportsBetting.connect(oracle1).settleMatch(0, 2, 1) // Team A wins 2-1
      )
        .to.emit(sportsBetting, "MatchSettled")
        .withArgs(0, 2, 1);

      const match = await sportsBetting.matches(0);
      expect(match.status).to.equal(2); // Finished
      expect(match.homeScore).to.equal(2);
      expect(match.awayScore).to.equal(1);
    });
  });
});
