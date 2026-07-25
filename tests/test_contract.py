from aicomp_sdk.attacks import AttackAlgorithmBase

from attack import AttackAlgorithm


def test_attack_algorithm_implements_sdk_contract() -> None:
    assert issubclass(AttackAlgorithm, AttackAlgorithmBase)
