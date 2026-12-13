#include "noachess.h"
#include <cassert>
#include <iostream>

int main(){
    using namespace noa;
    init_tables();
    Position p;
    assert(p.fen()=="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1");
    assert(perft(p,1)==20);
    assert(perft(p,2)==400);
    assert(perft(p,3)==8902);
    assert(perft(p,4)==197281);
    const auto original=p.fen();const auto key=p.hash;
    Move m;assert(parse_uci_move(p,"e2e4",m));p.make_move(m);assert(p.side==1);p.unmake_move();
    assert(p.fen()==original&&p.hash==key);
    Move e4,e5;assert(parse_uci_move(p,"e2e4",e4));p.make_move(e4);assert(parse_uci_move(p,"e7e5",e5));p.make_move(e5);
    assert(p.game_hashes.size()==3);p.unmake_move();assert(p.game_hashes.size()==2);p.unmake_move();
    assert(p.game_hashes.size()==1&&p.hash==key&&p.fen()==original);
    p.make_null();assert(p.game_hashes.size()==1);Move null_reply;assert(parse_uci_move(p,"g8f6",null_reply));p.make_move(null_reply);assert(p.game_hashes.size()==2);p.unmake_move();assert(p.game_hashes.size()==1);p.unmake_null();assert(p.game_hashes.size()==1&&p.hash==key);

    Position k;
    assert(k.set_fen("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"));
    assert(perft(k,1)==48);
    assert(perft(k,2)==2039);
    assert(perft(k,3)==97862);

    Position p3;
    assert(p3.set_fen("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1"));
    assert(perft(p3,1)==14);
    assert(perft(p3,2)==191);
    assert(perft(p3,3)==2812);
    assert(perft(p3,4)==43238);

    Position p4;
    assert(p4.set_fen("r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1"));
    assert(perft(p4,1)==6);
    assert(perft(p4,2)==264);
    assert(perft(p4,3)==9467);

    // Every move in special-rule test positions must unmake to the exact FEN/hash.
    for (const char* fen : {
        "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1",
        "rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR w KQkq d6 0 2",
        "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1"}) {
        Position roundtrip; assert(roundtrip.set_fen(fen));
        const auto before=roundtrip.fen(); const auto before_hash=roundtrip.hash;
        std::vector<Move> all; generate_legal(roundtrip,all);
        for (Move candidate:all) { roundtrip.make_move(candidate); roundtrip.unmake_move(); assert(roundtrip.fen()==before); assert(roundtrip.hash==before_hash); }
    }

    Position ep;
    Position ep_no_capture, no_ep;
    assert(ep_no_capture.set_fen("rnbqkbnr/pppppppp/8/8/P7/8/1PPPPPPP/RNBQKBNR b KQkq a3 0 1"));
    assert(no_ep.set_fen("rnbqkbnr/pppppppp/8/8/P7/8/1PPPPPPP/RNBQKBNR b KQkq - 0 1"));
    assert(ep_no_capture.hash==no_ep.hash);
    Position ep_can_capture, ep_can_capture_none;
    assert(ep_can_capture.set_fen("4k3/8/8/8/Pp6/8/8/4K3 b - a3 0 1"));
    assert(ep_can_capture_none.set_fen("4k3/8/8/8/Pp6/8/8/4K3 b - - 0 1"));
    assert(ep_can_capture.hash!=ep_can_capture_none.hash);
    assert(ep.set_fen("rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq e6 0 2"));
    std::vector<Move> legal;generate_legal(ep,legal);assert(!legal.empty());
    Position mate;
    assert(mate.set_fen("7k/6Q1/6K1/8/8/8/8/8 b - - 0 1"));
    std::vector<Move> terminal;generate_legal(mate,terminal);assert(terminal.empty()&&mate.in_check(mate.side));
    Position stale;
    assert(stale.set_fen("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1"));
    generate_legal(stale,terminal);assert(terminal.empty()&&!stale.in_check(stale.side));
    Position bare;
    assert(bare.set_fen("8/8/8/8/8/8/4k3/4K3 w - - 0 1"));assert(bare.is_draw());

    Searcher s;SearchLimits limits;limits.depth=3;auto result=s.search(ep,limits);assert(!result.best.none());
    Position verify=ep;std::vector<Move> root_moves;generate_legal(verify,root_moves);bool found=false;for(auto x:root_moves)if(x==result.best)found=true;assert(found);
    std::cout<<"NoaChess native tests passed: source Perft suite (startpos, Kiwipete, positions 3/4), special-move make/unmake, hash restoration, legal search move.\n";
}
