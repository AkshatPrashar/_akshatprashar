// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract SportsBetting is Ownable, ReentrancyGuard {
    struct Match {
        uint256 matchId;
        string homeTeam;
        string awayTeam;
        uint256 matchTime;
        uint256 homeOdds;
        uint256 awayOdds;
        uint256 drawOdds;
        MatchStatus status;
        uint256 homeScore;
        uint256 awayScore;
        address oracle;
    }

    struct Bet {
        uint256 betId;
        address bettor;
        uint256 matchId;
        BetType betType;
        uint256 amount;
        uint256 odds;
        bool isSettled;
        uint256 potentialPayout;
        uint256 betTime;
    }

    enum MatchStatus { Pending, Live, Finished, Cancelled }
    enum BetType { HomeWin, AwayWin, Draw }

    mapping(uint256 => Match) public matches;
    mapping(uint256 => Bet) public bets;
    mapping(address => uint256[]) public userBets;
    mapping(uint256 => uint256[]) public matchBets;
    
    uint256 public totalMatches;
    uint256 public totalBets;
    uint256 public totalVolume;
    uint256 public houseEdge; // Percentage (e.g., 5 for 5%)
    uint256 public minBetAmount;
    uint256 public maxBetAmount;
    
    address[] public oracles;
    uint256[] public matchList;
    uint256[] public activeBets;
    
    event MatchCreated(uint256 indexed matchId, string homeTeam, string awayTeam);
    event BetPlaced(uint256 indexed betId, address indexed bettor, uint256 matchId, BetType betType);
    event MatchSettled(uint256 indexed matchId, uint256 homeScore, uint256 awayScore);
    event BetSettled(uint256 indexed betId, address indexed bettor, bool won, uint256 payout);
    event OracleAdded(address indexed oracle);
    event OracleRemoved(address indexed oracle);

    constructor(
        uint256 _houseEdge,
        uint256 _minBetAmount,
        uint256 _maxBetAmount
    ) {
        houseEdge = _houseEdge;
        minBetAmount = _minBetAmount;
        maxBetAmount = _maxBetAmount;
    }

    modifier onlyOracle() {
        require(isOracle(msg.sender), "Not authorized oracle");
        _;
    }

    function addOracle(address _oracle) external onlyOwner {
        require(_oracle != address(0), "Invalid oracle address");
        require(!isOracle(_oracle), "Oracle already exists");

        oracles.push(_oracle);
        emit OracleAdded(_oracle);
    }

    function removeOracle(address _oracle) external onlyOwner {
        require(isOracle(_oracle), "Oracle does not exist");

        for (uint256 i = 0; i < oracles.length; i++) {
            if (oracles[i] == _oracle) {
                oracles[i] = oracles[oracles.length - 1];
                oracles.pop();
                break;
            }
        }

        emit OracleRemoved(_oracle);
    }

    function createMatch(
        string memory _homeTeam,
        string memory _awayTeam,
        uint256 _matchTime,
        uint256 _homeOdds,
        uint256 _awayOdds,
        uint256 _drawOdds
    ) external onlyOracle {
        require(_matchTime > block.timestamp, "Match time must be in future");
        require(_homeOdds > 100 && _awayOdds > 100 && _drawOdds > 100, "Invalid odds");

        uint256 matchId = totalMatches;
        matches[matchId] = Match({
            matchId: matchId,
            homeTeam: _homeTeam,
            awayTeam: _awayTeam,
            matchTime: _matchTime,
            homeOdds: _homeOdds,
            awayOdds: _awayOdds,
            drawOdds: _drawOdds,
            status: MatchStatus.Pending,
            homeScore: 0,
            awayScore: 0,
            oracle: msg.sender
        });

        matchList.push(matchId);
        totalMatches++;

        emit MatchCreated(matchId, _homeTeam, _awayTeam);
    }

    function placeBet(
        uint256 _matchId,
        BetType _betType
    ) external payable nonReentrant {
        require(_matchId < totalMatches, "Invalid match ID");
        require(matches[_matchId].status == MatchStatus.Pending, "Match not available for betting");
        require(block.timestamp < matches[_matchId].matchTime, "Match already started");
        require(msg.value >= minBetAmount, "Bet amount too low");
        require(msg.value <= maxBetAmount, "Bet amount too high");

        Match storage matchData = matches[_matchId];
        uint256 odds = 0;
        
        if (_betType == BetType.HomeWin) {
            odds = matchData.homeOdds;
        } else if (_betType == BetType.AwayWin) {
            odds = matchData.awayOdds;
        } else if (_betType == BetType.Draw) {
            odds = matchData.drawOdds;
        }

        require(odds > 0, "Invalid bet type for this match");

        uint256 betId = totalBets;
        uint256 potentialPayout = (msg.value * odds) / 100;

        bets[betId] = Bet({
            betId: betId,
            bettor: msg.sender,
            matchId: _matchId,
            betType: _betType,
            amount: msg.value,
            odds: odds,
            isSettled: false,
            potentialPayout: potentialPayout,
            betTime: block.timestamp
        });

        userBets[msg.sender].push(betId);
        matchBets[_matchId].push(betId);
        activeBets.push(betId);
        totalBets++;
        totalVolume += msg.value;

        emit BetPlaced(betId, msg.sender, _matchId, _betType);
    }

    function settleMatch(
        uint256 _matchId,
        uint256 _homeScore,
        uint256 _awayScore
    ) external onlyOracle {
        require(_matchId < totalMatches, "Invalid match ID");
        require(matches[_matchId].status == MatchStatus.Pending, "Match already settled");
        require(block.timestamp >= matches[_matchId].matchTime, "Match not finished yet");

        matches[_matchId].status = MatchStatus.Finished;
        matches[_matchId].homeScore = _homeScore;
        matches[_matchId].awayScore = _awayScore;

        // Settle all bets for this match
        uint256[] memory matchBetIds = matchBets[_matchId];
        for (uint256 i = 0; i < matchBetIds.length; i++) {
            settleBet(matchBetIds[i]);
        }

        emit MatchSettled(_matchId, _homeScore, _awayScore);
    }

    function settleBet(uint256 _betId) internal {
        require(_betId < totalBets, "Invalid bet ID");
        require(!bets[_betId].isSettled, "Bet already settled");

        Bet storage bet = bets[_betId];
        Match storage matchData = matches[bet.matchId];
        
        require(matchData.status == MatchStatus.Finished, "Match not finished");

        bool won = false;
        uint256 payout = 0;

        if (bet.betType == BetType.HomeWin && matchData.homeScore > matchData.awayScore) {
            won = true;
            payout = bet.potentialPayout;
        } else if (bet.betType == BetType.AwayWin && matchData.awayScore > matchData.homeScore) {
            won = true;
            payout = bet.potentialPayout;
        } else if (bet.betType == BetType.Draw && matchData.homeScore == matchData.awayScore) {
            won = true;
            payout = bet.potentialPayout;
        }

        bet.isSettled = true;
        removeFromActiveBets(_betId);

        if (won && payout > 0) {
            payable(bet.bettor).transfer(payout);
        }

        emit BetSettled(_betId, bet.bettor, won, payout);
    }

    function cancelMatch(uint256 _matchId) external onlyOracle {
        require(_matchId < totalMatches, "Invalid match ID");
        require(matches[_matchId].status == MatchStatus.Pending, "Match already settled");

        matches[_matchId].status = MatchStatus.Cancelled;

        // Refund all bets for this match
        uint256[] memory matchBetIds = matchBets[_matchId];
        for (uint256 i = 0; i < matchBetIds.length; i++) {
            uint256 betId = matchBetIds[i];
            if (!bets[betId].isSettled) {
                bets[betId].isSettled = true;
                payable(bets[betId].bettor).transfer(bets[betId].amount);
                removeFromActiveBets(betId);
                emit BetSettled(betId, bets[betId].bettor, false, bets[betId].amount);
            }
        }
    }

    function getUserBets(address _user) external view returns (uint256[] memory) {
        return userBets[_user];
    }

    function getMatchBets(uint256 _matchId) external view returns (uint256[] memory) {
        return matchBets[_matchId];
    }

    function getActiveBets() external view returns (uint256[] memory) {
        return activeBets;
    }

    function getMatch(uint256 _matchId) external view returns (Match memory) {
        require(_matchId < totalMatches, "Invalid match ID");
        return matches[_matchId];
    }

    function getBet(uint256 _betId) external view returns (Bet memory) {
        require(_betId < totalBets, "Invalid bet ID");
        return bets[_betId];
    }

    function isOracle(address _address) public view returns (bool) {
        for (uint256 i = 0; i < oracles.length; i++) {
            if (oracles[i] == _address) {
                return true;
            }
        }
        return false;
    }

    function updateHouseEdge(uint256 _newHouseEdge) external onlyOwner {
        require(_newHouseEdge <= 20, "House edge too high");
        houseEdge = _newHouseEdge;
    }

    function updateBetLimits(uint256 _minBet, uint256 _maxBet) external onlyOwner {
        require(_minBet > 0, "Invalid min bet");
        require(_maxBet > _minBet, "Invalid max bet");
        minBetAmount = _minBet;
        maxBetAmount = _maxBet;
    }

    function withdrawHouseFunds() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }

    function removeFromActiveBets(uint256 _betId) internal {
        for (uint256 i = 0; i < activeBets.length; i++) {
            if (activeBets[i] == _betId) {
                activeBets[i] = activeBets[activeBets.length - 1];
                activeBets.pop();
                break;
            }
        }
    }
}
